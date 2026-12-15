#Requires -Version 7.2
<#
.SYNOPSIS
    Builds the Word (.docx) assessment report templates (Italian and English).

.DESCRIPTION
    Reads TemplateContent.psd1 (bilingual content organised along the Veeam Best
    Practice guides bp.veeam.com/vbr and bp.veeam.com/security) plus the tool's
    RuleCatalog.psd1 and SecurityAnalyzerMap.psd1, and writes a self-contained
    WordprocessingML package per language. No Office installation is needed.

    The template contains:
      - cover, document information, automatic table of contents;
      - one block per assessment area with the Veeam guideline, the current
        state placeholder, a rating drop-down (Good / Attention / Risk / N/A),
        the recommendation and the related automated check IDs;
      - remediation plan, roadmap, appendices with references and the mapping
        between automated checks and document sections.

.PARAMETER Language
    Languages to build: it, en (default both).

.PARAMETER OutputPath
    Destination folder (default: this script's folder).

.EXAMPLE
    pwsh .\templates\New-VBRAssessmentTemplate.ps1
#>
[CmdletBinding()]
param(
    [ValidateSet('it', 'en')]
    [string[]]$Language = @('it', 'en'),
    [string]$OutputPath = $PSScriptRoot
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression

$content = Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot 'TemplateContent.psd1')
$catalog = Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot '..\config\RuleCatalog.psd1')
$scaMap  = Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot '..\config\SecurityAnalyzerMap.psd1')

# ---------------------------------------------------------------- layout constants
$PageW      = 11906          # A4 portrait, twentieths of a point
$PageH      = 16838
$Margin     = 1418           # 2.5 cm
$TextWidth  = $PageW - 2 * $Margin
$FontBody   = 'Segoe UI'
$FontHead   = 'Segoe UI Semibold'
$C = @{
    Navy = '1A365D'; Blue = '2B6CB0'; Blue2 = '2C5282'; Text = '2D3748'; Grey = '718096'
    Light = 'F7FAFC'; Border = 'CBD5E0'; BpFill = 'EBF4FF'; NoteFill = 'FFF8E1'; NoteBorder = 'D69E2E'
}
$RatingColors = @{
    'Good'      = @('C6F6D5', '22543D')
    'Attention' = @('FEEBC8', '7B341E')
    'Risk'      = @('FED7D7', '822727')
    'N/A'       = @('EDF2F7', '4A5568')
}
$NsW = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'
$NsR = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships'

# ---------------------------------------------------------------- helpers
function ConvertTo-XmlText([string]$Text) {
    # Content files use ASCII apostrophes; render them typographically.
    [Security.SecurityElement]::Escape($Text.Replace("'", [string][char]0x2019))
}

function New-RunProps {
    param([switch]$Bold, [switch]$Italic, [string]$Color, [int]$Size, [string]$Highlight, [string]$Font, [string]$Style)
    # Child order follows the CT_RPr schema sequence.
    $p = ''
    if ($Style)     { $p += "<w:rStyle w:val=`"$Style`"/>" }
    if ($Font)      { $p += "<w:rFonts w:ascii=`"$Font`" w:hAnsi=`"$Font`" w:cs=`"$Font`"/>" }
    if ($Bold)      { $p += '<w:b/><w:bCs/>' }
    if ($Italic)    { $p += '<w:i/><w:iCs/>' }
    if ($Color)     { $p += "<w:color w:val=`"$Color`"/>" }
    if ($Size)      { $p += "<w:sz w:val=`"$Size`"/><w:szCs w:val=`"$Size`"/>" }
    if ($Highlight) { $p += "<w:highlight w:val=`"$Highlight`"/>" }
    if ($p) { "<w:rPr>$p</w:rPr>" } else { '' }
}

function New-Run([string]$Text, [string]$RunProps = '') {
    "<w:r>$RunProps<w:t xml:space=`"preserve`">$(ConvertTo-XmlText $Text)</w:t></w:r>"
}

function ConvertTo-Runs {
    <# Inline markup: **bold**, [[placeholder]]. Extra run properties apply to every run. #>
    param([string]$Text, [hashtable]$Base = @{})
    $out = [Text.StringBuilder]::new()
    foreach ($piece in [regex]::Split($Text, '(\*\*.+?\*\*|\[\[.*?\]\])')) {
        if ($piece -eq '') { continue }
        $props = $Base.Clone()
        if ($piece -match '^\*\*(.+)\*\*$') {
            $props.Bold = $true
            [void]$out.Append((New-Run $Matches[1] (New-RunProps @props)))
        }
        elseif ($piece -match '^\[\[(.*)\]\]$') {
            $inner = $Matches[1].Trim()
            if (-not $inner) { $inner = '…' }
            $props.Highlight = 'yellow'
            [void]$out.Append((New-Run "[$inner]" (New-RunProps @props)))
        }
        else {
            [void]$out.Append((New-Run $piece (New-RunProps @props)))
        }
    }
    $out.ToString()
}

function New-Para {
    param(
        [string]$Runs, [string]$Style, [switch]$Bullet, [switch]$KeepNext,
        [ValidateSet('', 'bp', 'note')][string]$Box = '',
        [int]$Before = -1, [int]$After = -1, [string]$Align, [string]$Tabs
    )
    # Child order follows the CT_PPr schema sequence.
    $p = ''
    if ($Style)    { $p += "<w:pStyle w:val=`"$Style`"/>" }
    if ($KeepNext) { $p += '<w:keepNext/>' }
    if ($Bullet)   { $p += '<w:numPr><w:ilvl w:val="0"/><w:numId w:val="1"/></w:numPr>' }
    if ($Box) {
        $bc = if ($Box -eq 'bp') { $C.Blue } else { $C.NoteBorder }
        $fill = if ($Box -eq 'bp') { $C.BpFill } else { $C.NoteFill }
        $p += "<w:pBdr><w:left w:val=`"single`" w:sz=`"24`" w:space=`"8`" w:color=`"$bc`"/></w:pBdr>"
        $p += "<w:shd w:val=`"clear`" w:color=`"auto`" w:fill=`"$fill`"/>"
    }
    if ($Tabs) { $p += "<w:tabs>$Tabs</w:tabs>" }
    if ($Before -ge 0 -or $After -ge 0) {
        $sp = '<w:spacing'
        if ($Before -ge 0) { $sp += " w:before=`"$Before`"" }
        if ($After -ge 0)  { $sp += " w:after=`"$After`"" }
        $p += "$sp/>"
    }
    if ($Box) {
        if ($Bullet) { $p += '<w:ind w:left="560" w:right="113" w:hanging="300"/>' }
        else         { $p += '<w:ind w:left="200" w:right="113"/>' }
    }
    if ($Align) { $p += "<w:jc w:val=`"$Align`"/>" }
    $ppr = if ($p) { "<w:pPr>$p</w:pPr>" } else { '' }
    "<w:p>$ppr$Runs</w:p>"
}

$script:RelIds   = [ordered]@{}   # url -> rId
$script:SdtId    = 1000
function Get-LinkRelId([string]$Url) {
    if (-not $script:RelIds.Contains($Url)) { $script:RelIds[$Url] = 'rIdL' + ($script:RelIds.Count + 1) }
    $script:RelIds[$Url]
}
function New-Hyperlink([string]$Url, [string]$Text = $Url, [int]$Size = 0) {
    $rid = Get-LinkRelId $Url
    $rp = if ($Size) { New-RunProps -Style 'Hyperlink' -Size $Size } else { New-RunProps -Style 'Hyperlink' }
    "<w:hyperlink r:id=`"$rid`" w:history=`"1`">$(New-Run $Text $rp)</w:hyperlink>"
}

function New-DropDown {
    param([string]$Alias, [string[]]$Items, [string]$Shown)
    $script:SdtId++
    $list = ($Items | ForEach-Object { "<w:listItem w:displayText=`"$(ConvertTo-XmlText $_)`" w:value=`"$(ConvertTo-XmlText $_)`"/>" }) -join ''
    $rp = New-RunProps -Highlight 'yellow' -Size 18
    "<w:sdt><w:sdtPr>$rp<w:alias w:val=`"$(ConvertTo-XmlText $Alias)`"/><w:tag w:val=`"$(ConvertTo-XmlText $Alias)`"/><w:id w:val=`"$($script:SdtId)`"/><w:dropDownList>$list</w:dropDownList></w:sdtPr><w:sdtContent>$(New-Run $Shown $rp)</w:sdtContent></w:sdt>"
}

function New-Cell {
    param([string]$Inner, [int]$Width, [string]$Fill)
    $shd = if ($Fill) { "<w:shd w:val=`"clear`" w:color=`"auto`" w:fill=`"$Fill`"/>" } else { '' }
    "<w:tc><w:tcPr><w:tcW w:w=`"$Width`" w:type=`"dxa`"/>$shd<w:vAlign w:val=`"center`"/></w:tcPr>$Inner</w:tc>"
}

function New-Table {
    <#
      Rows: array of string arrays. First row is the header unless -NoHeader.
      Cell tokens {rating} / {priority} become drop-downs; a cell whose text is
      a rating label gets the rating colours when -Legend is set.
      -LabelColumn shades and bolds the first column (key/value tables).
    #>
    param([object[]]$Rows, [int[]]$Pct, [switch]$NoHeader, [switch]$Legend, [switch]$LabelColumn, [hashtable]$S)
    $widths = @($Pct | ForEach-Object { [int][math]::Floor($TextWidth * $_ / 100) })
    $widths[-1] += $TextWidth - ($widths | Measure-Object -Sum).Sum
    $sb = [Text.StringBuilder]::new()
    [void]$sb.Append('<w:tbl><w:tblPr><w:tblStyle w:val="VTable"/>')
    [void]$sb.Append("<w:tblW w:w=`"$TextWidth`" w:type=`"dxa`"/><w:tblLayout w:type=`"fixed`"/>")
    [void]$sb.Append('<w:tblLook w:val="04A0" w:firstRow="1" w:lastRow="0" w:firstColumn="0" w:lastColumn="0" w:noHBand="0" w:noVBand="1"/></w:tblPr><w:tblGrid>')
    foreach ($w in $widths) { [void]$sb.Append("<w:gridCol w:w=`"$w`"/>") }
    [void]$sb.Append('</w:tblGrid>')
    for ($r = 0; $r -lt $Rows.Count; $r++) {
        $row = @($Rows[$r])
        $isHeader = (-not $NoHeader) -and $r -eq 0
        [void]$sb.Append('<w:tr><w:trPr><w:cantSplit/>')
        if ($isHeader) { [void]$sb.Append('<w:tblHeader/>') }
        [void]$sb.Append('</w:trPr>')
        for ($ci = 0; $ci -lt $widths.Count; $ci++) {
            $cellText = if ($ci -lt $row.Count) { [string]$row[$ci] } else { '' }
            $fill = $null
            if ($isHeader) {
                $runs = New-Run $cellText (New-RunProps -Bold -Color 'FFFFFF' -Size 18)
                $fill = $C.Navy
            }
            elseif ($cellText -eq '{rating}') {
                $runs = New-DropDown -Alias $S.RatingH -Items @('Good', 'Attention', 'Risk', 'N/A') -Shown $S.Select
            }
            elseif ($cellText -eq '{priority}') {
                $runs = New-DropDown -Alias $S.Priority -Items $S.Priorities -Shown $S.Select
            }
            elseif ($Legend -and $RatingColors.ContainsKey($cellText)) {
                $fill = $RatingColors[$cellText][0]
                $runs = New-Run $cellText (New-RunProps -Bold -Color $RatingColors[$cellText][1] -Size 18)
            }
            elseif ($LabelColumn -and $ci -eq 0) {
                $fill = $C.Light
                $runs = ConvertTo-Runs $cellText @{ Bold = $true; Size = 18; Color = $C.Navy }
            }
            else {
                $runs = ConvertTo-Runs $cellText @{ Size = 18 }
            }
            $inner = New-Para -Runs $runs -Style 'TableText'
            [void]$sb.Append((New-Cell -Inner $inner -Width $widths[$ci] -Fill $fill))
        }
        [void]$sb.Append('</w:tr>')
    }
    [void]$sb.Append('</w:tbl>')
    # An empty paragraph after a table keeps consecutive tables apart.
    [void]$sb.Append((New-Para -Runs '' -Before 0 -After 60))
    $sb.ToString()
}

function Expand-RuleList([string]$Rules) {
    if (-not $Rules) { return @() }
    foreach ($item in ($Rules -split ',')) {
        $id = $item.Trim()
        if ($id) { $id }
    }
}

# ---------------------------------------------------------------- package parts
function Get-StylesXml([string]$LangTag) {
    $rf = { param($f) "<w:rFonts w:ascii=`"$f`" w:hAnsi=`"$f`" w:cs=`"$f`" w:eastAsia=`"$f`"/>" }
    @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="$NsW">
<w:docDefaults><w:rPrDefault><w:rPr>$(& $rf $FontBody)<w:color w:val="$($C.Text)"/><w:sz w:val="20"/><w:szCs w:val="20"/><w:lang w:val="$LangTag" w:eastAsia="$LangTag" w:bidi="ar-SA"/></w:rPr></w:rPrDefault>
<w:pPrDefault><w:pPr><w:spacing w:after="120" w:line="276" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults>
<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/><w:qFormat/></w:style>
<w:style w:type="character" w:default="1" w:styleId="DefaultParagraphFont"><w:name w:val="Default Paragraph Font"/><w:uiPriority w:val="1"/><w:semiHidden/></w:style>
<w:style w:type="table" w:default="1" w:styleId="TableNormal"><w:name w:val="Normal Table"/><w:semiHidden/><w:tblPr><w:tblInd w:w="0" w:type="dxa"/><w:tblCellMar><w:top w:w="0" w:type="dxa"/><w:left w:w="108" w:type="dxa"/><w:bottom w:w="0" w:type="dxa"/><w:right w:w="108" w:type="dxa"/></w:tblCellMar></w:tblPr></w:style>
<w:style w:type="numbering" w:default="1" w:styleId="NoList"><w:name w:val="No List"/><w:semiHidden/></w:style>
<w:style w:type="paragraph" w:styleId="Title"><w:name w:val="Title"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/><w:pPr><w:spacing w:before="0" w:after="120" w:line="240" w:lineRule="auto"/></w:pPr><w:rPr>$(& $rf $FontHead)<w:color w:val="$($C.Navy)"/><w:sz w:val="56"/><w:szCs w:val="56"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Subtitle"><w:name w:val="Subtitle"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:qFormat/><w:pPr><w:spacing w:before="0" w:after="480"/></w:pPr><w:rPr>$(& $rf $FontBody)<w:color w:val="$($C.Blue)"/><w:sz w:val="36"/><w:szCs w:val="36"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Heading1"><w:name w:val="heading 1"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:uiPriority w:val="9"/><w:qFormat/><w:pPr><w:keepNext/><w:keepLines/><w:pageBreakBefore/><w:pBdr><w:bottom w:val="single" w:sz="8" w:space="4" w:color="$($C.Blue)"/></w:pBdr><w:spacing w:before="0" w:after="240"/><w:outlineLvl w:val="0"/></w:pPr><w:rPr>$(& $rf $FontHead)<w:color w:val="$($C.Navy)"/><w:sz w:val="34"/><w:szCs w:val="34"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Heading2"><w:name w:val="heading 2"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:uiPriority w:val="9"/><w:unhideWhenUsed/><w:qFormat/><w:pPr><w:keepNext/><w:keepLines/><w:spacing w:before="360" w:after="120"/><w:outlineLvl w:val="1"/></w:pPr><w:rPr>$(& $rf $FontHead)<w:color w:val="$($C.Blue)"/><w:sz w:val="27"/><w:szCs w:val="27"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Heading3"><w:name w:val="heading 3"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:uiPriority w:val="9"/><w:unhideWhenUsed/><w:qFormat/><w:pPr><w:keepNext/><w:keepLines/><w:spacing w:before="280" w:after="100"/><w:outlineLvl w:val="2"/></w:pPr><w:rPr>$(& $rf $FontHead)<w:color w:val="$($C.Blue2)"/><w:sz w:val="23"/><w:szCs w:val="23"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="TOCHeading"><w:name w:val="TOC Heading"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:pPr><w:keepNext/><w:pageBreakBefore/><w:spacing w:before="0" w:after="240"/></w:pPr><w:rPr>$(& $rf $FontHead)<w:color w:val="$($C.Navy)"/><w:sz w:val="34"/><w:szCs w:val="34"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="TOC1"><w:name w:val="toc 1"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:uiPriority w:val="39"/><w:pPr><w:tabs><w:tab w:val="right" w:leader="dot" w:pos="$TextWidth"/></w:tabs><w:spacing w:before="120" w:after="40"/></w:pPr><w:rPr><w:b/><w:bCs/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="TOC2"><w:name w:val="toc 2"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:uiPriority w:val="39"/><w:pPr><w:tabs><w:tab w:val="right" w:leader="dot" w:pos="$TextWidth"/></w:tabs><w:spacing w:after="20"/><w:ind w:left="220"/></w:pPr></w:style>
<w:style w:type="paragraph" w:styleId="TOC3"><w:name w:val="toc 3"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:uiPriority w:val="39"/><w:pPr><w:tabs><w:tab w:val="right" w:leader="dot" w:pos="$TextWidth"/></w:tabs><w:spacing w:after="20"/><w:ind w:left="440"/></w:pPr><w:rPr><w:color w:val="4A5568"/><w:sz w:val="18"/><w:szCs w:val="18"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="TableText"><w:name w:val="Table Text"/><w:basedOn w:val="Normal"/><w:qFormat/><w:pPr><w:spacing w:before="20" w:after="20" w:line="252" w:lineRule="auto"/></w:pPr><w:rPr><w:sz w:val="18"/><w:szCs w:val="18"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Footer"><w:name w:val="footer"/><w:basedOn w:val="Normal"/><w:pPr><w:tabs><w:tab w:val="right" w:pos="$TextWidth"/></w:tabs><w:spacing w:after="0"/></w:pPr><w:rPr><w:color w:val="$($C.Grey)"/><w:sz w:val="16"/><w:szCs w:val="16"/></w:rPr></w:style>
<w:style w:type="character" w:styleId="Hyperlink"><w:name w:val="Hyperlink"/><w:basedOn w:val="DefaultParagraphFont"/><w:uiPriority w:val="99"/><w:unhideWhenUsed/><w:rPr><w:color w:val="$($C.Blue)"/><w:u w:val="single"/></w:rPr></w:style>
<w:style w:type="table" w:styleId="VTable"><w:name w:val="Assessment Table"/><w:basedOn w:val="TableNormal"/><w:tblPr><w:tblBorders><w:top w:val="single" w:sz="4" w:space="0" w:color="$($C.Border)"/><w:left w:val="single" w:sz="4" w:space="0" w:color="$($C.Border)"/><w:bottom w:val="single" w:sz="4" w:space="0" w:color="$($C.Border)"/><w:right w:val="single" w:sz="4" w:space="0" w:color="$($C.Border)"/><w:insideH w:val="single" w:sz="4" w:space="0" w:color="$($C.Border)"/><w:insideV w:val="single" w:sz="4" w:space="0" w:color="$($C.Border)"/></w:tblBorders><w:tblCellMar><w:top w:w="60" w:type="dxa"/><w:left w:w="100" w:type="dxa"/><w:bottom w:w="60" w:type="dxa"/><w:right w:w="100" w:type="dxa"/></w:tblCellMar></w:tblPr></w:style>
</w:styles>
"@
}

function Get-NumberingXml {
    @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:numbering xmlns:w="$NsW">
<w:abstractNum w:abstractNumId="0"><w:multiLevelType w:val="hybridMultilevel"/>
<w:lvl w:ilvl="0"><w:start w:val="1"/><w:numFmt w:val="bullet"/><w:lvlText w:val="&#8226;"/><w:lvlJc w:val="left"/><w:pPr><w:ind w:left="360" w:hanging="300"/></w:pPr><w:rPr><w:rFonts w:ascii="Arial" w:hAnsi="Arial" w:cs="Arial"/><w:color w:val="$($C.Blue)"/></w:rPr></w:lvl>
<w:lvl w:ilvl="1"><w:start w:val="1"/><w:numFmt w:val="bullet"/><w:lvlText w:val="&#8211;"/><w:lvlJc w:val="left"/><w:pPr><w:ind w:left="720" w:hanging="300"/></w:pPr><w:rPr><w:rFonts w:ascii="Arial" w:hAnsi="Arial" w:cs="Arial"/></w:rPr></w:lvl>
</w:abstractNum>
<w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num>
</w:numbering>
"@
}

function Get-SettingsXml {
    @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:settings xmlns:w="$NsW"><w:defaultTabStop w:val="709"/><w:characterSpacingControl w:val="doNotCompress"/><w:updateFields w:val="true"/><w:compat><w:compatSetting w:name="compatibilityMode" w:uri="http://schemas.microsoft.com/office/word" w:val="15"/></w:compat></w:settings>
"@
}

function Get-FooterXml([hashtable]$S) {
    $rp = New-RunProps -Color $C.Grey -Size 16
    $runs = (New-Run $S.Footer $rp) + "<w:r>$rp<w:tab/></w:r>" + (New-Run "$($S.Page) " $rp) +
        "<w:r>$rp<w:fldChar w:fldCharType=`"begin`"/></w:r><w:r>$rp<w:instrText xml:space=`"preserve`"> PAGE </w:instrText></w:r><w:r>$rp<w:fldChar w:fldCharType=`"separate`"/></w:r>" +
        (New-Run '1' $rp) + "<w:r>$rp<w:fldChar w:fldCharType=`"end`"/></w:r>"
    @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:ftr xmlns:w="$NsW" xmlns:r="$NsR">$(New-Para -Runs $runs -Style 'Footer')</w:ftr>
"@
}

# ---------------------------------------------------------------- document body
function Get-DocumentXml([string]$Lang, [hashtable]$S) {
    $script:RelIds = [ordered]@{}
    $script:SdtId = 1000
    $body = [Text.StringBuilder]::new()
    $num = @(0, 0, 0)                      # h1, h2, h3 counters
    $groupActive = $false                  # current h2 groups checks (security pillars)
    $ruleSections = @{}                    # rule id -> list of section numbers
    $refSections = [ordered]@{}            # url -> list of section numbers
    $scaAllSection = $null
    $deferred = [Collections.Generic.List[object]]::new()   # placeholders for refs / rulemap

    $heading = {
        param([int]$Level, [string]$Text, [bool]$NoNum)
        $label = $Text
        if (-not $NoNum) {
            $num[$Level - 1]++
            for ($j = $Level; $j -lt 3; $j++) { $num[$j] = 0 }
            $label = (($num[0..($Level - 1)]) -join '.') + '  ' + $Text
        }
        [void]$body.Append((New-Para -Runs (New-Run $label) -Style "Heading$Level"))
        if ($NoNum) { '' } else { ($num[0..($Level - 1)]) -join '.' }
    }

    $blocks = @($content.Blocks)
    $skipNext = $false
    for ($bi = 0; $bi -lt $blocks.Count; $bi++) {
        $b = $blocks[$bi]
        if ($skipNext) { $skipNext = $false; continue }
        switch ($b.K) {
            'cover' {
                [void]$body.Append((New-Para -Runs '' -Before 2600 -After 0))
                [void]$body.Append((New-Para -Runs (New-Run $S.DocTitle) -Style 'Title'))
                [void]$body.Append((New-Para -Runs (New-Run $S.DocSubtitle) -Style 'Subtitle'))
                $rows = @(
                    @($S.CoverCustomer, '[[' + $(if ($Lang -eq 'it') { 'Nome cliente' } else { 'Customer name' }) + ']]'),
                    @($S.CoverScope, '[[' + $(if ($Lang -eq 'it') { 'Ambiente / backup server' } else { 'Environment / backup server' }) + ']]'),
                    @($S.CoverDate, '[[' + $(if ($Lang -eq 'it') { 'gg/mm/aaaa' } else { 'dd/mm/yyyy' }) + ']]'),
                    @($S.CoverVersion, '1.0'),
                    @($S.CoverAuthor, '[[Partner]]'),
                    @($S.CoverClass, $S.Confidential))
                [void]$body.Append((New-Table -Rows $rows -Pct @(30, 70) -NoHeader -LabelColumn -S $S))
            }
            'toc' {
                [void]$body.Append((New-Para -Runs (New-Run $S.Contents) -Style 'TOCHeading'))
                $fld = '<w:r><w:fldChar w:fldCharType="begin" w:dirty="true"/></w:r>' +
                       '<w:r><w:instrText xml:space="preserve"> TOC \o "1-3" \h \z \u </w:instrText></w:r>' +
                       '<w:r><w:fldChar w:fldCharType="separate"/></w:r>' +
                       (New-Run $S.TocHint (New-RunProps -Italic -Color $C.Grey)) +
                       '<w:r><w:fldChar w:fldCharType="end"/></w:r>'
                [void]$body.Append((New-Para -Runs $fld))
            }
            'h1' {
                [void](& $heading 1 $b[$Lang] ([bool]$b.NoNum))
                $groupActive = $false
            }
            'h2' {
                [void](& $heading 2 $b[$Lang] ([bool]$b.NoNum))
                $groupActive = [bool]$b.Group
            }
            'p' {
                [void]$body.Append((New-Para -Runs (ConvertTo-Runs $b[$Lang])))
            }
            'bullets' {
                foreach ($line in $b[$Lang]) { [void]$body.Append((New-Para -Runs (ConvertTo-Runs $line) -Bullet -After 60)) }
            }
            'note' {
                $runs = (New-Run $S.NoteLabel (New-RunProps -Bold -Italic -Color '7B341E' -Size 18)) +
                        (ConvertTo-Runs $b[$Lang] @{ Italic = $true; Color = '7B341E'; Size = 18 })
                [void]$body.Append((New-Para -Runs $runs -Box 'note' -Before 120 -After 200))
            }
            'table' {
                [void]$body.Append((New-Table -Rows $b[$Lang] -Pct $b.W -Legend:([bool]$b.Legend) -S $S))
            }
            'check' {
                $t = $b[$Lang]
                $level = if ($groupActive) { 3 } else { 2 }
                $sec = & $heading $level $t.T $false

                # Veeam guideline box
                [void]$body.Append((New-Para -Runs (New-Run $S.BPLabel.ToUpper() (New-RunProps -Bold -Color $C.Blue -Size 16)) -Box 'bp' -Before 60 -After 40 -KeepNext))
                foreach ($line in $t.BP) {
                    if ($line.StartsWith('- ')) {
                        [void]$body.Append((New-Para -Runs (ConvertTo-Runs $line.Substring(2) @{ Size = 19 }) -Box 'bp' -Bullet -After 40))
                    }
                    else {
                        [void]$body.Append((New-Para -Runs (ConvertTo-Runs $line @{ Size = 19 }) -Box 'bp' -After 60))
                    }
                }
                if ($b.Refs) {
                    $links = (New-Run "$($S.RefsLabel): " (New-RunProps -Bold -Color $C.Grey -Size 16))
                    $first = $true
                    foreach ($u in $b.Refs) {
                        if (-not $first) { $links += (New-Run '  ·  ' (New-RunProps -Color $C.Grey -Size 16)) }
                        $links += (New-Hyperlink -Url $u -Size 16)
                        $first = $false
                        if (-not $refSections.Contains($u)) { $refSections[$u] = [Collections.Generic.List[string]]::new() }
                        if (-not $refSections[$u].Contains($sec)) { $refSections[$u].Add($sec) }
                    }
                    [void]$body.Append((New-Para -Runs $links -Box 'bp' -After 160))
                }

                # Current state
                [void]$body.Append((New-Para -Runs (New-Run $S.FoundLabel (New-RunProps -Bold -Color $C.Navy)) -KeepNext -Before 60 -After 60))
                foreach ($line in $t.Found) {
                    if ($line.StartsWith('- ')) { [void]$body.Append((New-Para -Runs (ConvertTo-Runs $line.Substring(2)) -Bullet -After 60)) }
                    else { [void]$body.Append((New-Para -Runs (ConvertTo-Runs $line))) }
                }

                # A table right after a check holds its data: render it before the rating.
                if ($bi + 1 -lt $blocks.Count -and $blocks[$bi + 1].K -eq 'table') {
                    $dataTable = $blocks[$bi + 1]
                    [void]$body.Append((New-Table -Rows $dataTable[$Lang] -Pct $dataTable.W -S $S))
                    $skipNext = $true
                }

                # Rating / recommendation / automated checks
                $rulesText = if ($b.Rules) { $b.Rules } else { $S.Manual }
                $rows = @(@($S.RatingH, $S.RecoH, $S.RulesH), @('{rating}', "[[$($S.RecoPh)]]", $rulesText))
                [void]$body.Append((New-Table -Rows $rows -Pct @(18, 52, 30) -S $S))

                foreach ($id in (Expand-RuleList $b.Rules)) {
                    if ($id -match '\.\.') { $scaAllSection = $sec; continue }
                    if (-not $ruleSections.ContainsKey($id)) { $ruleSections[$id] = [Collections.Generic.List[string]]::new() }
                    if (-not $ruleSections[$id].Contains($sec)) { $ruleSections[$id].Add($sec) }
                }
            }
            'refs' {
                $marker = "@@REFS@@"
                [void]$body.Append($marker)
            }
            'rulemap' {
                [void]$body.Append('@@RULEMAP@@')
            }
            default { throw "Unknown block kind '$($b.K)'" }
        }
    }

    # Appendix A: references with the sections citing them
    $refRows = @(, @($S.RefsLabel, $S.MapH[3]))
    foreach ($u in $refSections.Keys) { $refRows += , @($u, ($refSections[$u] -join ', ')) }
    $refXml = New-Table -Rows $refRows -Pct @(80, 20) -S $S
    # Turn the URL cells into hyperlinks.
    foreach ($u in $refSections.Keys) {
        $plain = New-Run $u (New-RunProps -Size 18)
        $refXml = $refXml.Replace($plain, (New-Hyperlink -Url $u -Size 18))
    }

    # Appendix B: automated checks -> sections
    $mapRows = @(, $S.MapH)
    foreach ($id in ($catalog.Keys | Sort-Object)) {
        $r = $catalog[$id]
        $secs = if ($ruleSections.ContainsKey($id)) { $ruleSections[$id] -join ', ' } else { '—' }
        if (-not $ruleSections.ContainsKey($id)) { Write-Warning "[$Lang] Rule $id is not referenced by any template section." }
        $mapRows += , @($id, $r[$Lang].T, $S.Severity[$r.Severity], $secs)
    }
    foreach ($entry in ($scaMap.GetEnumerator() | Sort-Object { $_.Value.Code })) {
        $code = $entry.Value.Code
        $secs = if ($ruleSections.ContainsKey($code)) { $ruleSections[$code] -join ', ' } else { $scaAllSection }
        $mapRows += , @($code, $entry.Value[$Lang].T, $S.Severity[$entry.Value.Severity], $secs)
    }
    $mapXml = New-Table -Rows $mapRows -Pct @(12, 58, 14, 16) -S $S

    $bodyXml = $body.ToString().Replace('@@REFS@@', $refXml).Replace('@@RULEMAP@@', $mapXml)

    $sect = "<w:sectPr><w:footerReference w:type=`"default`" r:id=`"rIdFooter`"/><w:pgSz w:w=`"$PageW`" w:h=`"$PageH`"/>" +
            "<w:pgMar w:top=`"1418`" w:right=`"$Margin`" w:bottom=`"1418`" w:left=`"$Margin`" w:header=`"709`" w:footer=`"567`" w:gutter=`"0`"/><w:titlePg/></w:sectPr>"
    @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="$NsW" xmlns:r="$NsR"><w:body>$bodyXml$sect</w:body></w:document>
"@
}

function Get-DocumentRelsXml {
    $links = ($script:RelIds.GetEnumerator() | ForEach-Object {
        "<Relationship Id=`"$($_.Value)`" Type=`"$NsR/hyperlink`" Target=`"$([Security.SecurityElement]::Escape($_.Key))`" TargetMode=`"External`"/>"
    }) -join ''
    @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rIdStyles" Type="$NsR/styles" Target="styles.xml"/><Relationship Id="rIdSettings" Type="$NsR/settings" Target="settings.xml"/><Relationship Id="rIdNumbering" Type="$NsR/numbering" Target="numbering.xml"/><Relationship Id="rIdFooter" Type="$NsR/footer" Target="footer1.xml"/>$links</Relationships>
"@
}

function Get-CoreXml([hashtable]$S) {
    $now = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')
    @"
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" xmlns:dcmitype="http://purl.org/dc/dcmitype/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><dc:title>$(ConvertTo-XmlText "$($S.DocTitle) – $($S.DocSubtitle)")</dc:title><dc:creator>VeeamVBRAssessment</dc:creator><dc:language>$($S.Lang)</dc:language><dcterms:created xsi:type="dcterms:W3CDTF">$now</dcterms:created><dcterms:modified xsi:type="dcterms:W3CDTF">$now</dcterms:modified></cp:coreProperties>
"@
}

$ContentTypes = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/><Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/><Override PartName="/word/settings.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.settings+xml"/><Override PartName="/word/numbering.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.numbering+xml"/><Override PartName="/word/footer1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"/><Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/><Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/></Types>
'@
$RootRels = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/><Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/></Relationships>
'@
$AppXml = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties"><Application>VeeamVBRAssessment</Application></Properties>
'@

# ---------------------------------------------------------------- build
if (-not (Test-Path $OutputPath)) { New-Item -ItemType Directory -Path $OutputPath | Out-Null }
$utf8 = [Text.UTF8Encoding]::new($false)

foreach ($lang in $Language) {
    $S = $content.Strings[$lang]
    $S.Priority = if ($lang -eq 'it') { 'Priorità' } else { 'Priority' }
    $docXml = Get-DocumentXml -Lang $lang -S $S           # fills $script:RelIds
    $parts = [ordered]@{
        '[Content_Types].xml'          = $ContentTypes
        '_rels/.rels'                  = $RootRels
        'docProps/core.xml'            = Get-CoreXml $S
        'docProps/app.xml'             = $AppXml
        'word/document.xml'            = $docXml
        'word/_rels/document.xml.rels' = Get-DocumentRelsXml
        'word/styles.xml'              = Get-StylesXml $S.Lang
        'word/numbering.xml'           = Get-NumberingXml
        'word/settings.xml'            = Get-SettingsXml
        'word/footer1.xml'             = Get-FooterXml $S
    }

    # Fail early on malformed XML.
    foreach ($k in $parts.Keys) {
        try { [void]([xml]$parts[$k]) } catch { throw "Malformed XML in ${k}: $($_.Exception.Message)" }
    }

    $file = Join-Path $OutputPath ("VBR-Assessment-Template_{0}.docx" -f $lang.ToUpper())
    if (Test-Path $file) { Remove-Item $file -Force }
    $fs = [IO.File]::Open($file, [IO.FileMode]::CreateNew)
    try {
        $zip = [IO.Compression.ZipArchive]::new($fs, [IO.Compression.ZipArchiveMode]::Create)
        foreach ($k in $parts.Keys) {
            $entry = $zip.CreateEntry($k, [IO.Compression.CompressionLevel]::Optimal)
            $w = [IO.StreamWriter]::new($entry.Open(), $utf8)
            $w.Write($parts[$k]); $w.Dispose()
        }
        $zip.Dispose()
    }
    finally { $fs.Dispose() }
    Write-Host ("Created {0} ({1:N0} KB, {2} links)" -f $file, ((Get-Item $file).Length / 1KB), $script:RelIds.Count)
}
