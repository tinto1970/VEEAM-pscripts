#Requires -Version 7.2
<#
.SYNOPSIS
    Security and best-practice assessment for Veeam Backup & Replication 13 and later.

.DESCRIPTION
    Runs read-only on the VBR backup server (Windows), collects the configuration through the Veeam PowerShell module
    and the local Windows host settings, evaluates ~90 checks (security, immutability, encryption, monitoring, jobs,
    repositories, OS hardening) plus the built-in Veeam Security & Compliance Analyzer, and produces:
      - Report_EN.html / Report_IT.html  self-contained HTML reports (printable to PDF)
      - Findings.csv                     all findings, bilingual columns (';' separated, UTF-8 BOM)
      - RawData.json                     raw collected data (can be re-rendered offline with -FromJson)
      - Assessment.log                   execution log
    and a ZIP archive of the output folder.

    No configuration is changed. The only action is an optional refresh of the Security & Compliance Analyzer.

.PARAMETER Customer
    Customer name printed on the report.

.PARAMETER Server
    VBR server to connect to. Default: localhost. Host-level (OS hardening) checks run only when the target is local.

.PARAMETER Credential
    Credential for Connect-VBRServer. Omit to use the current Windows session.

.PARAMETER Port
    VBR connection port. Omit to use the module default.

.PARAMETER OutputPath
    Folder where the output folder is created. Default: .\Reports next to this script.

.PARAMETER Language
    Report language(s): en, it. Default: both.

.PARAMETER SessionDays
    Days of job session history analysed. Default: 30.

.PARAMETER SkipSecurityAnalyzerRun
    Do not start a new Security & Compliance Analyzer scan; use the results of the last run.

.PARAMETER SkipHostChecks
    Skip Windows host hardening checks.

.PARAMETER FromJson
    Re-evaluate rules and regenerate reports from an existing RawData.json, without connecting to VBR.

.PARAMETER NoZip
    Do not create the ZIP archive.

.EXAMPLE
    .\Invoke-VBRAssessment.ps1 -Customer 'ACME S.p.A.'

.EXAMPLE
    .\Invoke-VBRAssessment.ps1 -Customer 'ACME' -Language it -SessionDays 60

.EXAMPLE
    .\Invoke-VBRAssessment.ps1 -FromJson .\Reports\VBR-Assessment_vbr01_20261214-1530\RawData.json
#>
[CmdletBinding()]
param(
    [string]$Customer = 'Customer',
    [string]$Server = 'localhost',
    [pscredential]$Credential,
    [int]$Port,
    [string]$OutputPath = (Join-Path $PSScriptRoot 'Reports'),
    [ValidateSet('en', 'it')][string[]]$Language = @('en', 'it'),
    [ValidateRange(1, 365)][int]$SessionDays = 30,
    [switch]$SkipSecurityAnalyzerRun,
    [switch]$SkipHostChecks,
    [string]$FromJson,
    [switch]$NoZip,
    [switch]$DebugLog
)

$ErrorActionPreference = 'Stop'
$ToolVersion = '1.0.0'

. (Join-Path $PSScriptRoot 'src\Core.ps1')
. (Join-Path $PSScriptRoot 'src\Collect-Host.ps1')
. (Join-Path $PSScriptRoot 'src\Collect-VBR.ps1')
. (Join-Path $PSScriptRoot 'src\Rules.ps1')
. (Join-Path $PSScriptRoot 'src\Report.ps1')

$script:Catalog = Import-PowerShellDataFile (Join-Path $PSScriptRoot 'config\RuleCatalog.psd1')
$script:ScaMap = Import-PowerShellDataFile (Join-Path $PSScriptRoot 'config\SecurityAnalyzerMap.psd1')
$Strings = Import-PowerShellDataFile (Join-Path $PSScriptRoot 'config\Strings.psd1')

function Import-VeeamModule {
    if (Get-Module Veeam.Backup.PowerShell) { return }
    try { Import-Module Veeam.Backup.PowerShell -ErrorAction Stop -WarningAction SilentlyContinue; return } catch { }
    $candidates = @()
    $core = (Get-ItemProperty 'HKLM:\SOFTWARE\Veeam\Veeam Backup and Replication' -ErrorAction SilentlyContinue).CorePath
    if ($core) { $candidates += Join-Path (Split-Path $core.TrimEnd('\') -Parent) 'Console\Veeam.Backup.PowerShell\Veeam.Backup.PowerShell.psd1' }
    $candidates += "$env:ProgramFiles\Veeam\Backup and Replication\Console\Veeam.Backup.PowerShell\Veeam.Backup.PowerShell.psd1"
    foreach ($c in $candidates) {
        if (Test-Path $c) { Import-Module $c -ErrorAction Stop -WarningAction SilentlyContinue; return }
    }
    throw 'Veeam.Backup.PowerShell module not found. Run the tool on the VBR server or on a machine with the VBR console installed.'
}

function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    return ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# ------------------------------------------------------------------------------------------------ setup
$started = Get-Date
$isLocal = $Server -in @('localhost', '127.0.0.1', '::1', '.', $env:COMPUTERNAME) -or $Server -like "$env:COMPUTERNAME.*"

if ($FromJson) {
    $raw = Get-Content -LiteralPath $FromJson -Raw -Encoding utf8 | ConvertFrom-Json -Depth 30
    $serverLabel = "$($raw.Meta.ServerName)"
}
else { $serverLabel = if ($isLocal) { $env:COMPUTERNAME } else { $Server } }

$folderName = 'VBR-Assessment_{0}_{1:yyyyMMdd-HHmm}' -f ($serverLabel -replace '[^\w\.-]', '_'), $started
$outDir = Join-Path $OutputPath $folderName
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

$script:Ctx = [pscustomobject]@{
    Meta     = [pscustomobject]@{
        ToolVersion = $ToolVersion; Customer = $Customer; ServerName = $serverLabel; CollectedAt = $started
        CollectedBy = "$env:USERDOMAIN\$env:USERNAME"; SessionDays = $SessionDays; IsLocal = $isLocal; DebugLog = [bool]$DebugLog
        Languages = $Language; PSVersion = $PSVersionTable.PSVersion.ToString()
    }
    Data     = [pscustomobject]@{ Vbr = $null; Host = $null }
    Findings = [System.Collections.Generic.List[object]]::new()
    Errors   = [System.Collections.Generic.List[object]]::new()
    LogFile  = Join-Path $outDir 'Assessment.log'
}

Write-Log "VBR Assessment v$ToolVersion - output: $outDir"

# ------------------------------------------------------------------------------------------------ collection
if ($FromJson) {
    Write-Log "Offline mode: loading $FromJson"
    $script:Ctx.Data = $raw.Data
    foreach ($e in @($raw.Errors)) { if ($e) { $script:Ctx.Errors.Add($e) } }
    $script:Ctx.Meta.CollectedAt = [datetime]$raw.Meta.CollectedAt
    $script:Ctx.Meta.CollectedBy = $raw.Meta.CollectedBy
    $script:Ctx.Meta.SessionDays = $raw.Meta.SessionDays
    $script:Ctx.Meta.IsLocal = $raw.Meta.IsLocal
    if (-not $PSBoundParameters.ContainsKey('Customer') -and $raw.Meta.Customer) { $script:Ctx.Meta.Customer = $raw.Meta.Customer }
}
else {
    if (-not (Test-IsAdmin)) { Write-Log 'Not running elevated: some host checks (Defender, BitLocker, Secure Boot, firewall) may be incomplete. Run as Administrator for full results.' 'WARN' }

    Write-Log 'Loading Veeam PowerShell module...'
    Import-VeeamModule
    Write-Log "Veeam.Backup.PowerShell $((Get-Module Veeam.Backup.PowerShell).Version) loaded"

    $connectedByUs = $false
    $session = $null
    try { $session = Get-VBRServerSession -ErrorAction SilentlyContinue } catch { }
    if (-not $session) {
        Write-Log "Connecting to VBR server '$Server'..."
        $p = @{ Server = $Server }
        if ($Credential) { $p.Credential = $Credential }
        if ($Port) { $p.Port = $Port }
        Connect-VBRServer @p
        $connectedByUs = $true
    }
    else { Write-Log "Reusing existing VBR session ($($session.Server) as $($session.User))" }

    try {
        Write-Log 'Collecting VBR configuration...'
        $script:Ctx.Data.Vbr = Get-VBRData -SessionDays $SessionDays -RunSecurityAnalyzer:(-not $SkipSecurityAnalyzerRun) -IsLocal:$isLocal
        $build = $script:Ctx.Data.Vbr.Server.Build
        Write-Log "VBR build $build" 'OK'
        if ($script:Ctx.Data.Vbr.Server.Major -and $script:Ctx.Data.Vbr.Server.Major -lt 13) { Write-Log "This tool targets VBR 13+; build $build detected - some checks may not apply." 'WARN' }
    }
    finally {
        if ($connectedByUs) { try { Disconnect-VBRServer } catch { } }
    }

    if ($isLocal -and -not $SkipHostChecks) {
        Write-Log 'Collecting Windows host configuration...'
        $script:Ctx.Data.Host = Get-HostData
    }
    elseif (-not $isLocal) { Write-Log 'Remote target: Windows host checks skipped (run the tool locally on the backup server for OS hardening checks).' 'WARN' }
}

# ------------------------------------------------------------------------------------------------ evaluation
Write-Log 'Evaluating rules...'
Invoke-AssessmentRules
$findings = @($script:Ctx.Findings)
$score = Get-AssessmentScore $findings

# ------------------------------------------------------------------------------------------------ outputs
if (-not $FromJson) {
    $rawOut = [ordered]@{ Meta = $script:Ctx.Meta; Data = $script:Ctx.Data; Errors = $script:Ctx.Errors }
    $rawOut | ConvertTo-Json -Depth 12 -WarningAction SilentlyContinue | Set-Content -LiteralPath (Join-Path $outDir 'RawData.json') -Encoding utf8
}

$findings | Sort-Object { $script:StatusOrder[$_.Status] }, { $script:SeverityOrder[$_.Severity] }, Id | ForEach-Object {
    [pscustomobject]@{
        Id = $_.Id; Category = $_.Category; Severity = $_.Severity; Status = $_.Status
        Title_EN = $_.Text.en.T; Title_IT = $_.Text.it.T
        Evidence = $_.Evidence; Affected = (@($_.Affected) -join ' | ')
        Recommendation_EN = $_.Text.en.R; Recommendation_IT = $_.Text.it.R
        Reference = $_.Reference; Source = $_.Source
    }
} | Export-Csv -LiteralPath (Join-Path $outDir 'Findings.csv') -Delimiter ';' -NoTypeInformation -Encoding utf8BOM

$reports = @()
foreach ($lang in $Language) {
    $file = Join-Path $outDir ("Report_{0}.html" -f $lang.ToUpper())
    New-HtmlReport -Lang $lang -Strings $Strings | Set-Content -LiteralPath $file -Encoding utf8
    $reports += $file
    Write-Log "Report written: $file" 'OK'
}

if (-not $NoZip) {
    $zip = "$outDir.zip"
    Compress-Archive -Path (Join-Path $outDir '*') -DestinationPath $zip -Force
    Write-Log "Archive: $zip" 'OK'
}

# ------------------------------------------------------------------------------------------------ console summary
$open = @($findings | Where-Object { $_.Status -in 'Fail', 'Warning' })
$bySev = 'Critical', 'High', 'Medium', 'Low' | ForEach-Object { '{0}={1}' -f $_, @($open | Where-Object Severity -eq $_).Count }
Write-Host ''
Write-Host ('=' * 78) -ForegroundColor DarkCyan
Write-Host (" Score: {0}/100 (grade {1})   Checks: {2}   Open: {3}  [{4}]" -f $(if ($null -ne $score) { $score } else { 'N/A' }), (Get-ScoreGrade $score), $findings.Count, $open.Count, ($bySev -join ', ')) -ForegroundColor Cyan
if ($script:Ctx.Errors.Count) { Write-Host (" Collection notes: {0} section(s) not collected - see the report / log" -f $script:Ctx.Errors.Count) -ForegroundColor Yellow }
Write-Host (" Output: {0}" -f $outDir) -ForegroundColor Cyan
Write-Host ('=' * 78) -ForegroundColor DarkCyan
Write-Log ("Completed in {0:N0} s" -f ((Get-Date) - $started).TotalSeconds)
