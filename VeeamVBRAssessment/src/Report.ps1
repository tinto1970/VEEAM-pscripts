# Renders a self-contained HTML report (no external resources) in the requested language.

function ConvertTo-HtmlText { param($Value) [System.Net.WebUtility]::HtmlEncode((Get-SafeString $Value)) }

function Format-Value {
    param($Value, [hashtable]$S)
    if ($null -eq $Value) { return '' }
    if ($Value -is [bool]) { return $(if ($Value) { $S.Yes } else { $S.No }) }
    if ($Value -is [datetime]) { if ($Value.Year -lt 2000) { return '' } return $Value.ToString('yyyy-MM-dd HH:mm') }
    if ($Value -is [System.Collections.IEnumerable] -and $Value -isnot [string]) { return (@($Value) | ForEach-Object { "$_" }) -join ', ' }
    return "$Value"
}

function Invoke-WithItem {
    # Invokes a column scriptblock with $_ bound to the row object.
    param([scriptblock]$Block, $Item)
    $out = @($Block.InvokeWithContext($null, [System.Collections.Generic.List[psvariable]]@([psvariable]::new('_', $Item))))
    if ($out.Count -eq 0) { return $null } elseif ($out.Count -eq 1) { return $out[0] } else { return , $out }
}

# Columns: array of @{ H = 'header text'; P = 'PropertyName' } or @{ H = '...'; E = { scriptblock using $_ } ; C = { css class scriptblock } }
function ConvertTo-HtmlTable {
    param([object[]]$Rows, [object[]]$Columns, [hashtable]$S, [string]$Empty)
    $rowsArr = @($Rows | Where-Object { $null -ne $_ })
    if ($rowsArr.Count -eq 0) { return "<p class='muted'>$(ConvertTo-HtmlText $(if ($Empty) { $Empty } else { $S.None }))</p>" }
    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.Append("<div class='tbl-wrap'><table class='data'><thead><tr>")
    foreach ($c in $Columns) { [void]$sb.Append("<th>$(ConvertTo-HtmlText $c.H)</th>") }
    [void]$sb.Append('</tr></thead><tbody>')
    foreach ($r in $rowsArr) {
        [void]$sb.Append('<tr>')
        foreach ($c in $Columns) {
            $val = if ($c.E) { Invoke-WithItem $c.E $r } else { $r.($c.P) }
            $cls = if ($c.C) { "$(Invoke-WithItem $c.C $r)" } else { '' }
            [void]$sb.Append("<td$(if($cls){" class='$cls'"})>$(ConvertTo-HtmlText (Format-Value $val $S))</td>")
        }
        [void]$sb.Append('</tr>')
    }
    [void]$sb.Append('</tbody></table></div>')
    return $sb.ToString()
}

function ConvertTo-KeyValueTable {
    param([System.Collections.Specialized.OrderedDictionary]$Pairs, [hashtable]$S)
    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.Append("<table class='kv'><tbody>")
    foreach ($k in $Pairs.Keys) { [void]$sb.Append("<tr><th>$(ConvertTo-HtmlText $k)</th><td>$(ConvertTo-HtmlText (Format-Value $Pairs[$k] $S))</td></tr>") }
    [void]$sb.Append('</tbody></table>')
    return $sb.ToString()
}

function Get-ReportCss {
    @'
:root{--ink:#1d2433;--muted:#5d6678;--line:#e3e7ee;--bg:#f6f7fa;--card:#fff;--accent:#0f6e74;--head:#14213d;
--crit:#9b1c31;--high:#d9480f;--med:#e09f1f;--low:#3b6fd8;--info:#7a8394;--pass:#2b8a3e;--fail:#c92a2a;--warn:#e8890c;--na:#9aa1ad}
*{box-sizing:border-box}body{margin:0;font-family:"Segoe UI",Roboto,Helvetica,Arial,sans-serif;color:var(--ink);background:var(--bg);font-size:14px;line-height:1.45}
header.top{background:var(--head);color:#fff;padding:28px 40px 22px}header.top h1{margin:0 0 6px;font-size:24px;font-weight:600;letter-spacing:.2px}
header.top .sub{color:#c9d2e3;font-size:13px}.meta{display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:8px 24px;margin-top:16px}
.meta div span{display:block;color:#9fb0cc;font-size:11px;text-transform:uppercase;letter-spacing:.6px}.meta div b{font-weight:600}
.conf{background:#fff4e6;color:#8a4b0a;border-bottom:1px solid #f5d9b5;padding:8px 40px;font-size:12px}
main{max-width:1280px;margin:0 auto;padding:24px 40px 60px}
nav.toc{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:14px 20px;margin-bottom:22px}
nav.toc a{color:var(--accent);text-decoration:none;margin-right:18px;white-space:nowrap;line-height:2}nav.toc a:hover{text-decoration:underline}
section{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:22px 26px;margin-bottom:22px}
h2{margin:0 0 14px;font-size:19px;color:var(--head);border-bottom:2px solid var(--accent);padding-bottom:6px;display:inline-block}
h3{font-size:15px;margin:22px 0 8px;color:var(--head)}h4{font-size:13px;margin:14px 0 6px;color:var(--muted);text-transform:uppercase;letter-spacing:.5px}
.muted{color:var(--muted)}.small{font-size:12px}
.summary-grid{display:grid;grid-template-columns:260px 1fr;gap:26px;align-items:start}
.score{text-align:center}.score svg{width:190px;height:190px}.score .grade{font-size:15px;color:var(--muted);margin-top:4px}
.tiles{display:grid;grid-template-columns:repeat(5,1fr);gap:10px;margin-bottom:18px}
.tile{border-radius:8px;padding:12px 14px;color:#fff}.tile .n{font-size:26px;font-weight:700;line-height:1.1}.tile .l{font-size:12px;opacity:.95}
.t-crit{background:var(--crit)}.t-high{background:var(--high)}.t-med{background:var(--med)}.t-low{background:var(--low)}.t-pass{background:var(--pass)}
table.cat{width:100%;border-collapse:collapse}table.cat td,table.cat th{padding:6px 8px;border-bottom:1px solid var(--line);text-align:left;font-size:13px}
table.cat th{color:var(--muted);font-weight:600;font-size:12px}
.bar{display:flex;height:12px;border-radius:6px;overflow:hidden;background:#eef0f4;min-width:160px}.bar span{display:block;height:100%}
.b-pass{background:var(--pass)}.b-warn{background:var(--warn)}.b-fail{background:var(--fail)}
.badge{display:inline-block;padding:1px 8px;border-radius:10px;font-size:11px;font-weight:600;color:#fff;white-space:nowrap;vertical-align:middle}
.s-Critical{background:var(--crit)}.s-High{background:var(--high)}.s-Medium{background:var(--med)}.s-Low{background:var(--low)}.s-Info{background:var(--info)}
.r-Pass{background:var(--pass)}.r-Fail{background:var(--fail)}.r-Warning{background:var(--warn)}.r-Info{background:var(--info)}.r-NA{background:var(--na)}.r-Error{background:#5f3dc4}
.toolbar{margin:4px 0 12px;display:flex;gap:8px;flex-wrap:wrap}.toolbar button{border:1px solid var(--line);background:#fff;border-radius:6px;padding:5px 12px;cursor:pointer;font-size:13px;color:var(--ink)}
.toolbar button.on{background:var(--accent);border-color:var(--accent);color:#fff}
details.f{border:1px solid var(--line);border-left:5px solid var(--na);border-radius:6px;margin:6px 0;background:#fff}
details.f.st-Fail{border-left-color:var(--fail)}details.f.st-Warning{border-left-color:var(--warn)}details.f.st-Pass{border-left-color:var(--pass)}details.f.st-Error{border-left-color:#5f3dc4}details.f.st-Info{border-left-color:var(--info)}
details.f summary{cursor:pointer;padding:8px 12px;display:grid;grid-template-columns:96px 72px 64px 1fr;gap:10px;align-items:center;list-style:none}
details.f summary::-webkit-details-marker{display:none}details.f summary .t{font-weight:600}details.f summary .ev{grid-column:4;color:var(--muted);font-size:12px;margin-top:-4px}
details.f .body{padding:4px 16px 14px 16px;border-top:1px dashed var(--line)}details.f .body p{margin:6px 0}
.lbl{font-weight:600;color:var(--head)}ul.aff{margin:4px 0 0 0;padding-left:20px;max-height:260px;overflow:auto;font-size:13px}
.fid{font-family:Consolas,Menlo,monospace;font-size:12px;color:var(--muted)}
.tbl-wrap{overflow-x:auto}table.data{width:100%;border-collapse:collapse;font-size:12.5px;margin:4px 0 10px}
table.data th{background:#f0f2f6;text-align:left;padding:6px 8px;border-bottom:1px solid var(--line);white-space:nowrap}
table.data td{padding:5px 8px;border-bottom:1px solid var(--line);vertical-align:top}table.data tr:nth-child(even) td{background:#fafbfc}
table.kv{border-collapse:collapse;font-size:13px;margin:4px 0 10px}table.kv th{text-align:left;color:var(--muted);font-weight:600;padding:4px 16px 4px 0;white-space:nowrap;vertical-align:top}table.kv td{padding:4px 0}
.cols{display:grid;grid-template-columns:1fr 1fr;gap:10px 30px}
td.bad{color:var(--fail);font-weight:600}td.warn{color:var(--warn);font-weight:600}td.good{color:var(--pass);font-weight:600}
.hide{display:none!important}footer{color:var(--muted);font-size:12px;text-align:center;margin-top:30px}
@media print{body{background:#fff;font-size:11px}header.top{-webkit-print-color-adjust:exact;print-color-adjust:exact}.toolbar,nav.toc{display:none}
section{border:none;padding:0 0 10px;page-break-inside:auto}details.f{page-break-inside:avoid}details.f .body{display:block}
.badge,.tile,.bar span,details.f{-webkit-print-color-adjust:exact;print-color-adjust:exact}main{padding:0 10px;max-width:none}}
@media (max-width:900px){.summary-grid,.cols{grid-template-columns:1fr}.tiles{grid-template-columns:repeat(2,1fr)}main,header.top{padding-left:16px;padding-right:16px}}
'@
}

function Get-ReportJs {
    @'
function filt(mode,btn){document.querySelectorAll('.toolbar .fbtn').forEach(b=>b.classList.remove('on'));btn.classList.add('on');
document.querySelectorAll('details.f').forEach(d=>{const st=d.dataset.st;let show=true;
if(mode==='open')show=(st==='Fail'||st==='Warning'||st==='Error');else if(mode==='pass')show=(st==='Pass');d.classList.toggle('hide',!show);});
document.querySelectorAll('.catblock').forEach(c=>{const vis=c.querySelectorAll('details.f:not(.hide)').length;c.classList.toggle('hide',vis===0);});}
function expandAll(o){document.querySelectorAll('details.f:not(.hide)').forEach(d=>d.open=o);}
window.addEventListener('beforeprint',()=>{document.querySelectorAll('details.f').forEach(d=>{d.dataset.wasOpen=d.open;d.open=true;});});
window.addEventListener('afterprint',()=>{document.querySelectorAll('details.f').forEach(d=>{d.open=(d.dataset.wasOpen==='true');});});
'@
}

function Get-ScoreRingSvg {
    param($Score, [string]$Label)
    $val = if ($null -eq $Score) { 0 } else { $Score }
    $color = if ($null -eq $Score) { '#9aa1ad' } elseif ($val -ge 90) { '#2b8a3e' } elseif ($val -ge 75) { '#5c940d' } elseif ($val -ge 60) { '#e09f1f' } elseif ($val -ge 40) { '#d9480f' } else { '#c92a2a' }
    $r = 78; $c = 2 * [math]::PI * $r; $dash = [math]::Round($c * $val / 100, 1)
    $txt = if ($null -eq $Score) { 'N/A' } else { "$val" }
    @"
<svg viewBox="0 0 190 190" role="img" aria-label="$Label $txt"><circle cx="95" cy="95" r="$r" fill="none" stroke="#eef0f4" stroke-width="16"/>
<circle cx="95" cy="95" r="$r" fill="none" stroke="$color" stroke-width="16" stroke-linecap="round" stroke-dasharray="$dash $c" transform="rotate(-90 95 95)"/>
<text x="95" y="100" text-anchor="middle" font-size="44" font-weight="700" fill="#14213d" font-family="Segoe UI,Arial">$txt</text>
<text x="95" y="128" text-anchor="middle" font-size="13" fill="#5d6678" font-family="Segoe UI,Arial">/ 100</text></svg>
"@
}

function New-HtmlReport {
    param([Parameter(Mandatory)][ValidateSet('en', 'it')][string]$Lang, [Parameter(Mandatory)][hashtable]$Strings)
    $S = $Strings[$Lang]
    $ctx = $script:Ctx
    $V = $ctx.Data.Vbr; $H = $ctx.Data.Host; $M = $ctx.Meta
    $findings = @($ctx.Findings)
    $catOrder = 'RESILIENCE', 'ACCESS', 'CONFIG', 'ENCRYPT', 'HOST', 'MALWARE', 'MONITOR', 'PLATFORM', 'REPO', 'JOBS', 'INFRA', 'SCA'
    $sortFind = { $script:StatusOrder[$_.Status] }, { $script:SeverityOrder[$_.Severity] }, { $_.Id }
    $score = Get-AssessmentScore $findings
    $grade = Get-ScoreGrade $score
    $e = { param($x) ConvertTo-HtmlText $x }
    $getText = { param($f) $f.Text[$Lang] }
    $sevText = { param($sv) $S["Sev_$sv"] }
    $stText = { param($st) $S["Status_$st"] }

    $sb = [System.Text.StringBuilder]::new()
    $null = $sb.Append("<!DOCTYPE html><html lang='$Lang'><head><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'>")
    $null = $sb.Append("<title>$(& $e "$($S.ReportTitle) - $($M.Customer) - $($M.ServerName)")</title><style>$(Get-ReportCss)</style></head><body>")

    # ---------------------------------------------------------------- header
    $null = $sb.Append("<header class='top'><h1>$(& $e $S.ReportTitle)</h1><div class='sub'>$(& $e $M.Customer)</div><div class='meta'>")
    $metaItems = [ordered]@{ $S.Customer = $M.Customer; $S.BackupServer = $M.ServerName; $S.VbrVersion = "$($V.Server.Build)"; $S.GeneratedOn = $M.CollectedAt.ToString('yyyy-MM-dd HH:mm'); $S.GeneratedBy = $M.CollectedBy; $S.ToolVersion = $M.ToolVersion }
    foreach ($k in $metaItems.Keys) { $null = $sb.Append("<div><span>$(& $e $k)</span><b>$(& $e $metaItems[$k])</b></div>") }
    $null = $sb.Append("</div></header><div class='conf'>$(& $e $S.Confidential)</div><main>")

    $null = $sb.Append("<nav class='toc'><b>$(& $e $S.Contents):</b> <a href='#summary'>$(& $e $S.ExecSummary)</a><a href='#top'>$(& $e $S.TopFindings)</a><a href='#findings'>$(& $e $S.AllFindings)</a><a href='#sca'>$(& $e $S.Analyzer)</a><a href='#inventory'>$(& $e $S.Inventory)</a><a href='#errors'>$(& $e $S.Errors)</a><a href='#method'>$(& $e $S.Methodology)</a> &nbsp; <a href='javascript:window.print()'>$(& $e $S.Print)</a></nav>")

    # ---------------------------------------------------------------- executive summary
    $open = @($findings | Where-Object { $_.Status -in 'Fail', 'Warning' })
    $cnt = @{}; foreach ($sv in 'Critical', 'High', 'Medium', 'Low') { $cnt[$sv] = @($open | Where-Object Severity -eq $sv).Count }
    $passed = @($findings | Where-Object Status -eq 'Pass').Count
    $null = $sb.Append("<section id='summary'><h2>$(& $e $S.ExecSummary)</h2><div class='summary-grid'><div class='score'>$(Get-ScoreRingSvg $score $S.Score)<div class='grade'>$(& $e $S.Score) &middot; $(& $e $S.Grade) <b>$grade</b></div><p class='small muted'>$(& $e $S.ScoreNote)</p></div><div>")
    $null = $sb.Append("<h4>$(& $e $S.FindingsBySeverity)</h4><div class='tiles'>")
    $null = $sb.Append("<div class='tile t-crit'><div class='n'>$($cnt.Critical)</div><div class='l'>$(& $sevText 'Critical')</div></div><div class='tile t-high'><div class='n'>$($cnt.High)</div><div class='l'>$(& $sevText 'High')</div></div><div class='tile t-med'><div class='n'>$($cnt.Medium)</div><div class='l'>$(& $sevText 'Medium')</div></div><div class='tile t-low'><div class='n'>$($cnt.Low)</div><div class='l'>$(& $sevText 'Low')</div></div><div class='tile t-pass'><div class='n'>$passed</div><div class='l'>$(& $e $S.Passed)</div></div></div>")
    $null = $sb.Append("<h4>$(& $e $S.ScoreByCategory)</h4><table class='cat'><thead><tr><th></th><th>$(& $e $S.Status_Pass)</th><th>$(& $e $S.Status_Warning)</th><th>$(& $e $S.Status_Fail)</th><th>$(& $e $S.ScoreShort)</th><th></th></tr></thead><tbody>")
    foreach ($cat in $catOrder) {
        $cf = @($findings | Where-Object Category -eq $cat); if (-not $cf) { continue }
        $p = @($cf | Where-Object Status -eq 'Pass').Count; $w = @($cf | Where-Object Status -eq 'Warning').Count; $f = @($cf | Where-Object Status -eq 'Fail').Count
        $tot = [math]::Max(1, $p + $w + $f); $cs = Get-AssessmentScore $cf
        $null = $sb.Append("<tr><td>$(& $e $S["Cat_$cat"])</td><td>$p</td><td>$w</td><td>$f</td><td>$(if($null -ne $cs){$cs}else{'-'})</td><td><div class='bar'><span class='b-pass' style='width:$([math]::Round(100*$p/$tot,1))%'></span><span class='b-warn' style='width:$([math]::Round(100*$w/$tot,1))%'></span><span class='b-fail' style='width:$([math]::Round(100*$f/$tot,1))%'></span></div></td></tr>")
    }
    $null = $sb.Append('</tbody></table>')
    if (-not $H) { $null = $sb.Append("<p class='small muted'>$(& $e $S.HostNotCollected)</p>") }
    $null = $sb.Append('</div></div></section>')

    # ---------------------------------------------------------------- top findings
    $top = @($findings | Where-Object { $_.Status -in 'Fail', 'Warning' -and $_.Severity -in 'Critical', 'High' } | Sort-Object { $script:SeverityOrder[$_.Severity] }, { $script:StatusOrder[$_.Status] }, Id)
    $null = $sb.Append("<section id='top'><h2>$(& $e $S.TopFindings)</h2><p class='muted small'>$(& $e $S.TopFindingsNote)</p>")
    if ($top.Count) {
        $null = $sb.Append("<div class='tbl-wrap'><table class='data'><thead><tr><th>$(& $e $S.Severity)</th><th>$(& $e $S.Id)</th><th>$(& $e $S.Check)</th><th>$(& $e $S.Evidence)</th><th>$(& $e $S.Recommendation)</th></tr></thead><tbody>")
        foreach ($f in $top) {
            $t = & $getText $f
            $null = $sb.Append("<tr><td><span class='badge s-$($f.Severity)'>$(& $sevText $f.Severity)</span></td><td class='fid'>$(& $e $f.Id)</td><td><b>$(& $e $t.T)</b><br><span class='small muted'>$(& $e $S["Cat_$($f.Category)"])</span></td><td>$(& $e $f.Evidence)</td><td>$(& $e $t.R)</td></tr>")
        }
        $null = $sb.Append('</tbody></table></div>')
    }
    else { $null = $sb.Append("<p>$(& $e $S.NoTopFindings)</p>") }
    $null = $sb.Append('</section>')

    # ---------------------------------------------------------------- detailed findings
    $null = $sb.Append("<section id='findings'><h2>$(& $e $S.AllFindings)</h2><div class='toolbar'><button class='fbtn on' onclick=""filt('all',this)"">$(& $e $S.FilterAll) ($($findings.Count))</button><button class='fbtn' onclick=""filt('open',this)"">$(& $e $S.FilterOpen) ($($open.Count))</button><button class='fbtn' onclick=""filt('pass',this)"">$(& $e $S.FilterPass) ($passed)</button><button onclick='expandAll(true)'>$(& $e $S.ExpandAll)</button><button onclick='expandAll(false)'>$(& $e $S.CollapseAll)</button></div>")
    foreach ($cat in $catOrder) {
        $cf = @($findings | Where-Object Category -eq $cat | Sort-Object $sortFind); if (-not $cf) { continue }
        $null = $sb.Append("<div class='catblock'><h3>$(& $e $S["Cat_$cat"])</h3>")
        foreach ($f in $cf) {
            $t = & $getText $f
            $null = $sb.Append("<details class='f st-$($f.Status)' data-st='$($f.Status)'><summary><span class='badge r-$($f.Status)'>$(& $stText $f.Status)</span><span class='badge s-$($f.Severity)'>$(& $sevText $f.Severity)</span><span class='fid'>$(& $e $f.Id)</span><span class='t'>$(& $e $t.T)</span>")
            if ($f.Evidence) { $null = $sb.Append("<span class='ev'>$(& $e $f.Evidence)</span>") }
            $null = $sb.Append("</summary><div class='body'>")
            if ($t.D) { $null = $sb.Append("<p><span class='lbl'>$(& $e $S.Risk):</span> $(& $e $t.D)</p>") }
            if ($t.R) { $null = $sb.Append("<p><span class='lbl'>$(& $e $S.Recommendation):</span> $(& $e $t.R)</p>") }
            if ($f.Evidence) { $null = $sb.Append("<p><span class='lbl'>$(& $e $S.Evidence):</span> $(& $e $f.Evidence)</p>") }
            $aff = @($f.Affected | Where-Object { $_ })
            if ($aff.Count) { $null = $sb.Append("<p class='lbl'>$(& $e $S.Affected) ($($aff.Count)):</p><ul class='aff'>"); foreach ($a in $aff) { $null = $sb.Append("<li>$(& $e $a)</li>") }; $null = $sb.Append('</ul>') }
            $src = if ($f.Source -eq 'SecurityAnalyzer') { $S.SourceAnalyzer } else { $S.SourceAssessment }
            $null = $sb.Append("<p class='small muted'>$(& $e $S.Source): $(& $e $src)")
            if ($f.Reference) { $null = $sb.Append(" &middot; $(& $e $S.Reference): <a href='$(& $e $f.Reference)' target='_blank' rel='noopener'>$(& $e $f.Reference)</a>") }
            $null = $sb.Append('</p></div></details>')
        }
        $null = $sb.Append('</div>')
    }
    $null = $sb.Append('</section>')

    # ---------------------------------------------------------------- Security & Compliance Analyzer
    $null = $sb.Append("<section id='sca'><h2>$(& $e $S.Analyzer)</h2><p class='small muted'>$(& $e $S.AnalyzerNote)</p>")
    $sca = $V.SecurityAnalyzer
    if ($sca) {
        if ($sca.Ran -and $sca.RunAt) { $null = $sb.Append("<p class='small'>$(& $e $S.AnalyzerRanAt) $(& $e ([datetime]$sca.RunAt).ToString('yyyy-MM-dd HH:mm'))</p>") } else { $null = $sb.Append("<p class='small'>$(& $e $S.AnalyzerNotRun)$(if($sca.RunError){' (' + (& $e $sca.RunError) + ')'})</p>") }
        $existingIds = @{}; foreach ($f in $findings) { $existingIds[$f.Id] = $f }
        $rows = @($sca.Results | Where-Object { $_ } | ForEach-Object {
                $mapEntry = $script:ScaMap[$_.Type]
                $cov = if ($mapEntry -and $mapEntry.CoveredBy -and $existingIds[$mapEntry.CoveredBy]) { "$($mapEntry.CoveredBy) ($(& $stText $existingIds[$mapEntry.CoveredBy].Status))" } else { '' }
                [pscustomobject]@{ Title = $(if ($mapEntry) { $mapEntry[$Lang].T } else { Split-CamelCase $_.Type }); Type = $(if ($mapEntry.Code) { "$($mapEntry.Code) $($_.Type)" } else { $_.Type }); Status = $_.Status; Covered = $cov; Note = $_.Note }
            } | Sort-Object { if ($_.Status -eq 'Ok') { 1 } else { 0 } }, Title)
        $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $rows -Columns @(
                    @{ H = $S.Check; P = 'Title' }, @{ H = $S.Type; P = 'Type' },
                    @{ H = $S.Status; P = 'Status'; C = { if ($_.Status -eq 'Ok') { 'good' } elseif ($_.Status -eq 'Violation') { 'bad' } else { 'warn' } } },
                    @{ H = $S.CoveredBy; P = 'Covered' }, @{ H = $S.Description; P = 'Note' })))
    }
    else { $null = $sb.Append("<p class='muted'>$(& $e $S.NotEvaluated)</p>") }
    $null = $sb.Append('</section>')

    # ---------------------------------------------------------------- inventory
    $null = $sb.Append("<section id='inventory'><h2>$(& $e $S.Inventory)</h2>")
    $null = $sb.Append("<div class='cols'><div><h3>$(& $e $S.BackupServer)</h3>")
    $srv = [ordered]@{ $S.Name = $(if ($V.Server.LocalhostName) { $V.Server.LocalhostName } else { $V.Server.Name }); 'Build' = $V.Server.Build; 'Patch' = $V.Server.PatchLevel; 'PowerShell module' = $V.Server.ModuleVersion; $S.Account = $V.Server.ConnectedAs; $S.Port = $V.Server.Port }
    $null = $sb.Append((ConvertTo-KeyValueTable $srv $S))
    if ($V.Database) { $null = $sb.Append("<h3>$(& $e $S.Database)</h3>"); $null = $sb.Append((ConvertTo-KeyValueTable ([ordered]@{ 'Engine' = $V.Database.Engine; $S.Host = "$($V.Database.Host)$(if($V.Database.Instance){'\' + $V.Database.Instance})"; $S.Port = $V.Database.Port; 'Database' = $V.Database.Database; 'Software' = ($V.Database.Products | ForEach-Object { "$($_.DisplayName) $($_.DisplayVersion)" }) }) $S)) }
    $null = $sb.Append("</div><div><h3>$(& $e $S.License)</h3>")
    if ($V.License) { $l = $V.License; $null = $sb.Append((ConvertTo-KeyValueTable ([ordered]@{ 'Edition' = $l.Edition; $S.Type = $l.Type; $S.State = $l.Status; 'Licensed to' = $l.LicensedTo; 'Expiration' = $l.ExpirationDate; 'Support ID' = $l.SupportId; 'Support expiration' = $l.SupportExpirationDate; 'Instances (used/licensed)' = "$($l.UsedInstances) / $($l.LicensedInstances)" }) $S)) }
    if ($V.Security) { $s2 = $V.Security; $null = $sb.Append("<h3>$(& $e $S.SecuritySettings)</h3>"); $null = $sb.Append((ConvertTo-KeyValueTable ([ordered]@{ 'FIPS' = $s2.FipsCompliantModeEnabled; 'Audit logs' = $s2.AuditLogsPath; 'Linux host policy' = $s2.LinuxHostPolicy; 'Certificate' = $s2.CertSubject; 'Issuer' = $s2.CertIssuer; 'Valid until' = $s2.CertNotAfter; 'Thumbprint' = $s2.CertThumbprint }) $S)) }
    $null = $sb.Append('</div></div>')

    if ($H -and $H.System) {
        $hs = $H.System
        $null = $sb.Append("<h3>$(& $e $S.ServerHost)</h3><div class='cols'><div>")
        $null = $sb.Append((ConvertTo-KeyValueTable ([ordered]@{ 'Hostname' = $hs.FQDN; 'OS' = "$($hs.OSCaption) ($($hs.DisplayVersion)) build $($hs.OSBuild).$($hs.UBR)"; 'Domain / workgroup' = "$($hs.Domain) ($(if($hs.PartOfDomain){'domain'}else{'workgroup'}))"; 'Hardware' = "$($hs.Manufacturer) $($hs.Model)"; 'CPU' = "$($hs.CPUName) - $($hs.CPUSockets) socket, $($hs.CPUCores) cores, $($hs.LogicalCPUs) logical"; 'RAM (GB)' = $hs.RAMGB; 'Last boot' = $hs.LastBoot; 'Time zone' = $hs.TimeZone; 'PowerShell' = $hs.PSVersion }) $S))
        $null = $sb.Append("</div><div><h4>$(& $e $S.Volumes)</h4>")
        $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $H.Volumes -Columns @(@{ H = 'Drive'; P = 'Drive' }, @{ H = 'Label'; P = 'Label' }, @{ H = 'FS'; P = 'FileSystem' }, @{ H = $S.Capacity; P = 'SizeGB' }, @{ H = $S.Free; P = 'FreeGB' }, @{ H = $S.FreePct; P = 'FreePct'; C = { if ($_.FreePct -lt 15) { 'bad' } } })))
        $null = $sb.Append("<h4>$(& $e $S.LocalAdmins)</h4>")
        $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $H.LocalAdmins -Columns @(@{ H = $S.Name; P = 'Member' }, @{ H = $S.Type; P = 'Class' })))
        $null = $sb.Append('</div></div>')
        $null = $sb.Append("<h4>$(& $e $S.VeeamServices)</h4>")
        $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $H.VeeamServices -Columns @(@{ H = $S.Name; P = 'Name' }, @{ H = $S.Description; P = 'DisplayName' }, @{ H = $S.State; P = 'State' }, @{ H = 'Start'; P = 'StartMode' }, @{ H = $S.Account; P = 'StartName' })))
        $null = $sb.Append("<h4>$(& $e $S.ListeningPorts)</h4>")
        $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $H.ListeningPorts -Columns @(@{ H = $S.Port; P = 'Port' }, @{ H = 'Address'; P = 'Address' }, @{ H = $S.Process; P = 'Process' })))
    }

    $null = $sb.Append("<h3>$(& $e $S.Repositories)</h3>")
    $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $V.Repositories -Columns @(
                @{ H = $S.Name; P = 'Name' }, @{ H = $S.Type; P = 'Type' }, @{ H = $S.Host; P = 'Host' }, @{ H = $S.Path; P = 'Path' },
                @{ H = $S.Immutable; E = { if ($_.IsHardened -and $_.ImmutabilityEnabled) { "$($S.Yes) ($($_.ImmutabilityDays) d)" } else { $S.No } } },
                @{ H = $S.Capacity; P = 'TotalGB' }, @{ H = $S.Free; P = 'FreeGB' }, @{ H = $S.FreePct; P = 'FreePct'; C = { if ($null -ne $_.FreePct -and $_.FreePct -lt 15) { 'bad' } } },
                @{ H = $S.Tasks; E = { if ($_.TaskLimitUnlimited) { 'unlimited' } else { $_.MaxTasks } } }, @{ H = 'Per-machine'; P = 'PerMachine' },
                @{ H = $S.Available; E = { -not $_.IsUnavailable }; C = { if ($_.IsUnavailable) { 'bad' } } })))
    if (@($V.ObjectStorageRepositories | Where-Object { $_ }).Count) {
        $null = $sb.Append("<h3>$(& $e $S.ObjectStorage)</h3>")
        $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $V.ObjectStorageRepositories -Columns @(
                    @{ H = $S.Name; P = 'Name' }, @{ H = $S.Type; P = 'Type' }, @{ H = 'Endpoint'; P = 'Endpoint' }, @{ H = 'Folder'; P = 'Folder' },
                    @{ H = $S.Immutable; E = { if ($_.ImmutabilityEnabled) { "$($S.Yes) ($($_.ImmutabilityDays) d, $($_.ImmutabilityMode))" } else { $S.No } }; C = { if (-not $_.ImmutabilityEnabled) { 'warn' } } },
                    @{ H = 'Size limit (GB)'; E = { if ($_.SizeLimitEnabled) { $_.SizeLimitGB } else { '' } } }, @{ H = 'Gateway'; P = 'Gateways' })))
    }
    if (@($V.ScaleOutRepositories | Where-Object { $_ }).Count) {
        $null = $sb.Append("<h3>$(& $e $S.Sobr)</h3>")
        $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $V.ScaleOutRepositories -Columns @(
                    @{ H = $S.Name; P = 'Name' }, @{ H = 'Policy'; P = 'PolicyType' }, @{ H = 'Performance tier'; E = { $_.Extents | ForEach-Object { $_.Name } } },
                    @{ H = 'Capacity tier'; E = { if ($_.CapacityTierEnabled) { "$(($_.CapacityExtents | ForEach-Object { $_.Name }) -join ', ') [copy=$($_.CapacityCopyPolicy), move=$($_.CapacityMovePolicy), $($_.OperationalRestoreDays) d]" } else { $S.No } } },
                    @{ H = "Capacity $($S.Encrypted)"; P = 'CapacityEncrypted' }, @{ H = 'Archive tier'; E = { if ($_.ArchiveTierEnabled) { $_.ArchiveExtent } else { $S.No } } }, @{ H = 'Per-machine'; P = 'UsePerVMBackupFiles' })))
    }

    $null = $sb.Append("<h3>$(& $e $S.Jobs)</h3>")
    $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows ($V.Jobs | Sort-Object TypeText, Name) -Columns @(
                @{ H = $S.Name; P = 'Name' }, @{ H = $S.Type; P = 'TypeText' }, @{ H = $S.Enabled; P = 'Enabled' }, @{ H = $S.Objects; P = 'ObjectsCount' }, @{ H = $S.Target; P = 'TargetRepoName' },
                @{ H = $S.Retention; E = { "$($_.RetentionValue) $($_.RetentionType) $($_.GFS)".Trim() } }, @{ H = $S.Encrypted; P = 'Encrypted' }, @{ H = 'Health check'; P = 'HealthCheck' }, @{ H = 'App-aware'; P = 'AppAware' },
                @{ H = $S.LastRun; P = 'LastRun' }, @{ H = $S.LastResult; P = 'LastResult'; C = { switch ($_.LastResult) { 'Failed' { 'bad' } 'Warning' { 'warn' } 'Success' { 'good' } } } })))
    $null = $sb.Append("<h3>$(& $e $S.SessionStats) ($($M.SessionDays) $(& $e $S.Days))</h3>")
    $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $V.SessionStats -Columns @(
                @{ H = $S.Name; P = 'JobName' }, @{ H = $S.Type; P = 'JobType' }, @{ H = $S.Sessions; P = 'Sessions' }, @{ H = 'Success'; P = 'Success' }, @{ H = $S.Warnings; P = 'Warning' },
                @{ H = $S.Failed; P = 'Failed'; C = { if ($_.Failed -gt 0) { 'bad' } } }, @{ H = $S.SuccessRate; P = 'SuccessRate'; C = { if ($null -ne $_.SuccessRate -and $_.SuccessRate -lt 95) { 'warn' } } }, @{ H = $S.LastRun; P = 'LastSession' })))
    if (@($V.SureBackupJobs | Where-Object { $_ }).Count) {
        $null = $sb.Append("<h3>$(& $e $S.SureBackup)</h3>")
        $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $V.SureBackupJobs -Columns @(@{ H = $S.Name; P = 'Name' }, @{ H = $S.Type; P = 'Mode' }, @{ H = $S.Enabled; P = 'Enabled' }, @{ H = $S.LastResult; P = 'LastResult' })))
    }
    if ($V.Tape -and (@($V.Tape.Libraries | Where-Object { $_ }).Count -or @($V.Tape.Jobs | Where-Object { $_ }).Count)) {
        $null = $sb.Append("<h3>$(& $e $S.Tape)</h3>")
        $null = $sb.Append((ConvertTo-KeyValueTable ([ordered]@{ 'Libraries' = $V.Tape.Libraries; 'Media pools' = ($V.Tape.MediaPools | ForEach-Object { "$($_.Name)$(if($_.Worm){' [WORM]'})$(if($_.Encrypted){' [enc]'})" }); 'Jobs' = ($V.Tape.Jobs | ForEach-Object { "$($_.Name) ($($_.LastResult))" }) }) $S))
    }

    $null = $sb.Append("<h3>$(& $e $S.Proxies)</h3>")
    $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $V.Proxies -Columns @(@{ H = $S.Name; P = 'Name' }, @{ H = $S.Type; P = 'Kind' }, @{ H = $S.Host; P = 'Host' }, @{ H = $S.Tasks; P = 'MaxTasks' }, @{ H = 'Transport'; P = 'TransportMode' }, @{ H = 'NBD SSL'; P = 'UseSsl' }, @{ H = $S.Enabled; E = { -not $_.IsDisabled } })))
    $null = $sb.Append("<h3>$(& $e $S.ManagedServers)</h3>")
    $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows ($V.ManagedServers | Sort-Object Type, Name) -Columns @(@{ H = $S.Name; P = 'Name' }, @{ H = $S.Type; P = 'Type' }, @{ H = $S.Description; P = 'Description' }, @{ H = 'API'; P = 'ApiVersion' }, @{ H = $S.Available; E = { -not $_.IsUnavailable }; C = { if ($_.IsUnavailable) { 'bad' } } })))

    $null = $sb.Append("<div class='cols'><div><h3>$(& $e $S.Roles)</h3>")
    $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $V.Roles -Columns @(@{ H = $S.Name; P = 'Name' }, @{ H = $S.Type; P = 'Type' }, @{ H = $S.Role; P = 'RoleName' })))
    $null = $sb.Append("</div><div><h3>$(& $e $S.ConfigBackup)</h3>")
    if ($V.ConfigBackup) { $c2 = $V.ConfigBackup; $null = $sb.Append((ConvertTo-KeyValueTable ([ordered]@{ $S.Enabled = $c2.Enabled; $S.Target = $c2.RepositoryName; $S.Encrypted = $c2.Encrypted; 'Schedule' = $c2.Schedule; $S.Retention = $c2.RestorePointsToKeep; $S.LastResult = $c2.LastResult; $S.LastRun = $c2.LastRun; 'Next run' = $c2.NextRun }) $S)) }
    $null = $sb.Append('</div></div>')

    $null = $sb.Append("<h3>$(& $e $S.Credentials)</h3>")
    $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows ($V.Credentials | Sort-Object AgeDays -Descending) -Columns @(@{ H = $S.User; P = 'UserName' }, @{ H = $S.Description; P = 'Description' }, @{ H = 'Last change (UTC)'; P = 'ChangeTimeUtc' }, @{ H = $S.AgeDays; P = 'AgeDays'; C = { if ($_.AgeDays -gt 365) { 'bad' } } })))

    $null = $sb.Append("<div class='cols'><div><h3>$(& $e $S.Notifications)</h3>")
    $mail = $V.Mail
    $null = $sb.Append((ConvertTo-KeyValueTable ([ordered]@{ 'E-mail' = $(if ($mail) { $mail.Enabled } else { '' }); 'SMTP' = $(if ($mail -and $mail.SmtpServer) { "$($mail.SmtpServer):$($mail.Port) TLS=$($mail.SSLEnabled)" } else { '' }); 'Recipient' = $(if ($mail) { $mail.Recipient } else { '' }); 'Syslog' = ($V.Syslog | ForEach-Object { "$($_.Server):$($_.Port)" }); 'SNMP' = $V.Snmp.Receivers; 'History (weeks)' = $(if ($V.History.KeepAllSessions) { 'all' } else { $V.History.RetentionLimitWeeks }) }) $S))
    $null = $sb.Append("<h3>$(& $e $S.TrafficRules)</h3>")
    $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $V.TrafficRules -Columns @(@{ H = $S.Name; P = 'Name' }, @{ H = 'Source'; P = 'Source' }, @{ H = $S.Target; P = 'Target' }, @{ H = $S.Encrypted; P = 'EncryptionEnabled' }, @{ H = 'Throttling'; P = 'Throttling' })))
    $null = $sb.Append("</div><div><h3>$(& $e $S.MalwareSettings)</h3>")
    if ($V.Malware) { $mw = $V.Malware; $null = $sb.Append((ConvertTo-KeyValueTable ([ordered]@{ 'Inline scan' = $mw.InlineMalwareScanEnabled; 'Sensitivity' = $mw.Sensitivity; 'File system activity analysis' = $mw.GuestIndexScanEnabled; 'IoC detection' = $mw.UseIndicatorsOfCompromiseEnabled; 'Detection engine' = $mw.DetectionEngine; 'Threat Hunter after detection' = $mw.StartThreatHunterAfterDetection; 'YARA rules' = @($V.YaraRules).Count }) $S)) }
    $null = $sb.Append("<h3>$(& $e $S.EncryptionKeys)</h3>")
    $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $V.EncryptionKeys -Columns @(@{ H = $S.Description; P = 'Description' }, @{ H = 'Modified (UTC)'; P = 'ModifiedUtc' }, @{ H = 'KMS'; P = 'IsKms' })))
    $null = $sb.Append('</div></div>')
    if (@($V.MalwareEvents | Where-Object { $_ }).Count) {
        $null = $sb.Append("<h3>$(& $e $S.MalwareEvents)</h3>")
        $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows ($V.MalwareEvents | Select-Object -First 100) -Columns @(@{ H = 'Date'; P = 'DetectionTime' }, @{ H = 'Object'; P = 'ObjectName' }, @{ H = $S.Type; P = 'Type' }, @{ H = 'Source'; P = 'Source' }, @{ H = $S.State; P = 'State' }, @{ H = $S.Status; P = 'Status' }, @{ H = $S.Description; P = 'Message' })))
    }
    $null = $sb.Append('</section>')

    # ---------------------------------------------------------------- errors / methodology
    $null = $sb.Append("<section id='errors'><h2>$(& $e $S.Errors)</h2>")
    if ($ctx.Errors.Count) { $null = $sb.Append("<p class='small muted'>$(& $e $S.ErrorsNote)</p>"); $null = $sb.Append((ConvertTo-HtmlTable -S $S -Rows $ctx.Errors -Columns @(@{ H = 'Section'; P = 'Section' }, @{ H = 'Error'; P = 'Error' }))) }
    else { $null = $sb.Append("<p>$(& $e $S.NoErrors)</p>") }
    $null = $sb.Append("</section><section id='method'><h2>$(& $e $S.Methodology)</h2><p>$(& $e $S.MethodologyText)</p></section>")
    $null = $sb.Append("<footer>$(& $e $S.ReportTitle) &middot; $(& $e $M.ServerName) &middot; $(& $e $M.CollectedAt.ToString('yyyy-MM-dd HH:mm')) &middot; v$(& $e $M.ToolVersion)</footer></main><script>$(Get-ReportJs)</script></body></html>")
    return $sb.ToString()
}







