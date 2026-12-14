# Core helpers: logging, safe collection, findings model, scoring.

$script:Ctx = $null
$script:Catalog = $null
$script:ScaMap = $null

function Write-Log {
    param(
        [Parameter(Mandatory)][string]$Message,
        [ValidateSet('INFO', 'WARN', 'ERROR', 'DEBUG', 'OK')][string]$Level = 'INFO'
    )
    $line = '{0:yyyy-MM-dd HH:mm:ss} [{1,-5}] {2}' -f (Get-Date), $Level, $Message
    $color = switch ($Level) { 'WARN' { 'Yellow' } 'ERROR' { 'Red' } 'DEBUG' { 'DarkGray' } 'OK' { 'Green' } default { 'Gray' } }
    if ($Level -ne 'DEBUG' -or ($script:Ctx -and $script:Ctx.Meta.DebugLog)) { Write-Host $line -ForegroundColor $color }
    if ($script:Ctx -and $script:Ctx.LogFile) { Add-Content -LiteralPath $script:Ctx.LogFile -Value $line -Encoding utf8 }
}

# Runs a collector block; any error is logged and recorded, never fatal.
function Invoke-Collector {
    param([Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][scriptblock]$ScriptBlock)
    $sw = [Diagnostics.Stopwatch]::StartNew()
    try {
        $result = & $ScriptBlock
        Write-Log ("  {0} ({1} ms)" -f $Name, $sw.ElapsedMilliseconds) 'DEBUG'
        return $result
    }
    catch {
        Write-Log ("  {0} FAILED: {1}" -f $Name, $_.Exception.Message) 'WARN'
        $script:Ctx.Errors.Add([pscustomobject]@{ Section = $Name; Error = $_.Exception.Message })
        return $null
    }
}

# Flattens nested enumerables (some Veeam cmdlets return a List as one pipeline object).
function ConvertTo-FlatArray {
    param($InputObject)
    $out = [System.Collections.Generic.List[object]]::new()
    foreach ($item in @($InputObject)) {
        if ($null -eq $item) { continue }
        if ($item -is [System.Collections.IEnumerable] -and $item -isnot [string] -and $item -isnot [System.Collections.IDictionary]) {
            foreach ($sub in $item) { if ($null -ne $sub) { $out.Add($sub) } }
        }
        else { $out.Add($item) }
    }
    # Emit items one by one (callers wrap with @() when they need an array)
    foreach ($o in $out) { $o }
}

# Veeam DataSize / numbers / strings like "250 GB (268310671360)" -> bytes
function ConvertTo-Bytes {
    param($Value)
    if ($null -eq $Value) { return $null }
    if ($Value.PSObject.Properties['InBytes']) { return [double]$Value.InBytes }
    if ($Value -is [ValueType]) { return [double]$Value }
    $s = "$Value"
    if ($s -match '\((\d+)\)') { return [double]$Matches[1] }
    if ($s -match '^\d+$') { return [double]$s }
    return $null
}

function ConvertTo-GB { param($Bytes) if ($null -eq $Bytes) { return $null } [math]::Round($Bytes / 1GB, 1) }

function Get-SafeString { param($Value) if ($null -eq $Value) { '' } else { "$Value" } }

# Short "a, b, c (+N more)" representation used in evidence strings
function Join-Short {
    param([object[]]$Items, [int]$Max = 8)
    $arr = @($Items | Where-Object { $null -ne $_ -and "$_" -ne '' })
    if ($arr.Count -le $Max) { return ($arr -join ', ') }
    return (($arr | Select-Object -First $Max) -join ', ') + " (+$($arr.Count - $Max))"
}

# Result object returned by rule scriptblocks
function New-Result {
    param(
        [Parameter(Mandatory)][ValidateSet('Pass', 'Fail', 'Warning', 'Info', 'NA', 'Error')][string]$Status,
        [string]$Evidence = '',
        [object[]]$Affected = @(),
        [ValidateSet('Critical', 'High', 'Medium', 'Low', 'Info')][string]$Severity
    )
    $r = @{ Status = $Status; Evidence = $Evidence; Affected = @($Affected | ForEach-Object { "$_" }) }
    if ($Severity) { $r.Severity = $Severity }
    return $r
}

function Add-Finding {
    param(
        [Parameter(Mandatory)][string]$Id,
        [Parameter(Mandatory)][string]$Status,
        [string]$Evidence = '',
        [object[]]$Affected = @(),
        [string]$Severity,
        [string]$Category,
        [hashtable]$Text,       # optional @{ en = @{T;D;R}; it = @{T;D;R} } for dynamic rules (e.g. SCA)
        [string]$Reference,
        [string]$Source = 'Assessment'
    )
    $def = $script:Catalog[$Id]
    if (-not $def -and -not $Text) { throw "Rule '$Id' is not defined in the catalog" }
    if (-not $Text) { $Text = @{ en = $def.en; it = $def.it } }
    $f = [pscustomobject]@{
        Id        = $Id
        Category  = if ($Category) { $Category } else { $def.Category }
        Severity  = if ($Severity) { $Severity } else { $def.Severity }
        Status    = $Status
        Evidence  = $Evidence
        Affected  = $(if (@($Affected).Count -gt 150) { @($Affected | Select-Object -First 150) + "... (+$(@($Affected).Count - 150))" } else { @($Affected) })
        Text      = $Text
        Reference = if ($Reference) { $Reference } elseif ($def) { $def.Ref } else { '' }
        Source    = $Source
    }
    $script:Ctx.Findings.Add($f)
}

# Executes a rule defensively and records its finding(s).
function Test-Rule {
    param([Parameter(Mandatory)][string]$Id, [Parameter(Mandatory)][scriptblock]$Test, [switch]$RequiresHost)
    if ($RequiresHost -and -not $script:Ctx.Data.Host) { return }
    try {
        $results = & $Test
        foreach ($r in @($results)) {
            if ($null -eq $r) { continue }
            Add-Finding -Id $Id @r
        }
    }
    catch {
        Add-Finding -Id $Id -Status 'Error' -Evidence ("Rule evaluation error: " + $_.Exception.Message)
    }
}

$script:SeverityWeight = @{ Critical = 10; High = 6; Medium = 3; Low = 1; Info = 0 }
$script:SeverityOrder = @{ Critical = 0; High = 1; Medium = 2; Low = 3; Info = 4 }
$script:StatusOrder = @{ Fail = 0; Warning = 1; Error = 2; Info = 3; Pass = 4; NA = 5 }

# Weighted score: Pass = full credit, Warning = half credit, Fail = none. Info/NA/Error excluded.
function Get-AssessmentScore {
    param([object[]]$Findings)
    $total = 0.0; $got = 0.0
    foreach ($f in $Findings) {
        $w = $script:SeverityWeight[$f.Severity]
        if (-not $w) { continue }
        switch ($f.Status) {
            'Pass' { $total += $w; $got += $w }
            'Warning' { $total += $w; $got += $w / 2 }
            'Fail' { $total += $w }
        }
    }
    if ($total -eq 0) { return $null }
    return [int][math]::Round(100 * $got / $total)
}

function Get-ScoreGrade {
    param($Score)
    if ($null -eq $Score) { return 'N/A' }
    if ($Score -ge 90) { 'A' } elseif ($Score -ge 75) { 'B' } elseif ($Score -ge 60) { 'C' } elseif ($Score -ge 40) { 'D' } else { 'E' }
}

function Split-CamelCase { param([string]$Text) ($Text -creplace '(?<=[a-z0-9])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])', ' ').Trim() }

