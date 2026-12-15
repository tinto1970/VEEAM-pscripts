# VBR Assessment

Security and best-practice assessment tool for **Veeam Backup & Replication 13 and later**, meant to be run on the
customer's Windows backup server. It collects the configuration read-only, evaluates 88 checks plus the 38 checks of the
built-in Veeam Security & Compliance Analyzer, and produces a bilingual report (English / Italian).

The approach is similar to [AsBuiltReport.Veeam.VBR](https://github.com/AsBuiltReport/AsBuiltReport.Veeam.VBR), but
this tool is an **assessment**, not as-built documentation: every check returns a result (Pass / Warning / Fail), a
severity, evidence, the affected objects and a recommendation. It has no external dependencies, so nothing has to be
installed on the customer's server.

## Requirements

| | |
|---|---|
| VBR | 13.0 or later (tested on 13.2.0.193) on Windows |
| PowerShell | 7.2+ (the VBR 13 PowerShell module requires PowerShell 7) |
| Rights | Local Administrator on the backup server (elevated prompt) and a VBR role able to read the configuration (Backup Administrator recommended) |
| Modules | `Veeam.Backup.PowerShell` (installed with the VBR console). Nothing else |

## Usage

Copy the whole folder to the backup server, then from an **elevated** PowerShell 7 prompt:

```powershell
# If the folder was downloaded or copied from another machine
Get-ChildItem -Recurse .\ | Unblock-File

.\Invoke-VBRAssessment.ps1 -Customer 'ACME S.p.A.'
```

or without changing the execution policy:

```powershell
pwsh -ExecutionPolicy Bypass -File .\Invoke-VBRAssessment.ps1 -Customer 'ACME S.p.A.'
```

A run takes about 30-60 seconds on a small environment. Larger environments take longer, mostly in the job session
history.

### Parameters

| Parameter | Default | Description |
|---|---|---|
| `-Customer` | `Customer` | Customer name printed on the report |
| `-Server` | `localhost` | VBR server. OS hardening checks run only when the target is local |
| `-Credential` | current user | Credential for `Connect-VBRServer` |
| `-Port` | module default | VBR connection port |
| `-OutputPath` | `.\Reports` | Where the output folder and ZIP are created |
| `-Language` | `en`,`it` | Report language(s) |
| `-SessionDays` | `30` | Days of job session history analysed |
| `-SkipSecurityAnalyzerRun` | off | Use the last Security & Compliance Analyzer results instead of starting a new scan |
| `-SkipHostChecks` | off | Skip Windows host hardening checks |
| `-FromJson <file>` | | Re-run the rules and regenerate the reports from a saved `RawData.json`, without connecting to VBR |
| `-NoZip` | off | Do not create the ZIP archive |
| `-DebugLog` | off | Log the timing of every collector |

### Examples

```powershell
# Italian report only, 60 days of session history
.\Invoke-VBRAssessment.ps1 -Customer 'ACME' -Language it -SessionDays 60

# Re-render at the office from the data collected at the customer's site (e.g. after improving a rule)
.\Invoke-VBRAssessment.ps1 -FromJson .\Reports\VBR-Assessment_VBR01_20261214-1530\RawData.json -Customer 'ACME'
```

## Output

`Reports\VBR-Assessment_<server>_<yyyyMMdd-HHmm>\` (and a `.zip` of it):

| File | Content |
|---|---|
| `Report_EN.html`, `Report_IT.html` | Self-contained report: executive summary with score, priority findings, detailed findings (filterable), Security & Compliance Analyzer results, configuration inventory, collection notes, methodology. Print it to PDF from the browser (all details are expanded when printing) |
| `Findings.csv` | All findings with bilingual titles and recommendations (`;` separator, UTF-8 BOM, opens directly in Excel) |
| `RawData.json` | All collected data (input for `-FromJson`) |
| `Assessment.log` | Execution log |

> The output contains customer infrastructure details (server names, accounts, IP addresses, repository paths).
> **No passwords or secrets are collected**: for stored credentials only the user name, description and last change
> date are read.

### Score

Weighted score from 0 to 100 over the evaluated checks: Pass = full credit, Warning = half credit, Fail = none. The
weights are Critical 10, High 6, Medium 3 and Low 1. Info, N/A and Error results are not scored. Grades: A ≥ 90,
B ≥ 75, C ≥ 60, D ≥ 40, E < 40.

## Word report template

`templates\VBR-Assessment-Template_IT.docx` and `templates\VBR-Assessment-Template_EN.docx` are the skeleton of the
consultant's deliverable: the written assessment document that goes to the customer together with (or instead of) the
HTML report. The structure follows the Veeam best practice guides, so every rating is backed by Veeam's own guidance:

| Chapter | Veeam guide section |
|---|---|
| Requirements and SLAs | [bp.veeam.com/vbr](https://bp.veeam.com/vbr) – Assess (data gathering, SLA definition) |
| Production environment, Veeam infrastructure | Design and Build (backup server, database, proxy and repository sizing) |
| Operations | Operate (job methods, guest processing, backup copy, replication, SureBackup) |
| Security | [bp.veeam.com/security](https://bp.veeam.com/security) – System Resilience, Least Privilege Access, Assume Breach, Proactive Validation |
| Remediation plan, roadmap, reference architecture, conclusions | — |

Each assessment area contains:

* a **Veeam guideline** box summarising the best practice, with links to the guide pages;
* a **Current state** placeholder (yellow `[...]` text) and, where useful, a data table to fill in;
* a **rating** drop-down (Good / Attention / Risk / N/A), the recommendation and the IDs of the related automated
  checks of this tool (Pass / Warning / Fail map to Good / Attention / Risk).

Appendix B maps every rule ID and Security & Compliance Analyzer code to the document section where it is discussed,
so the findings of the HTML report or `Findings.csv` can be carried into the document quickly. Consultant notes
(orange boxes) explain how to use the template and must be deleted before delivery; press F9 to update the table of
contents.

The `.docx` files are generated, so do not edit them by hand. To change the content, edit
`templates\TemplateContent.psd1` (bilingual text, `[[placeholder]]` and `**bold**` markup) and rebuild:

```powershell
pwsh .\templates\New-VBRAssessmentTemplate.ps1            # both languages
pwsh .\templates\New-VBRAssessmentTemplate.ps1 -Language it
```

The generator needs no Office installation. It warns if a rule in `config\RuleCatalog.psd1` is not referenced by any
template section.

## What it does (and does not) do

* **Read-only**. It changes no Veeam or Windows setting.
* The only action it runs is `Start-VBRSecurityComplianceAnalyzer`, which refreshes the built-in analyzer. It takes a
  few seconds and is equivalent to clicking *Analyze* in the console. Disable it with `-SkipSecurityAnalyzerRun`.
* `Get-VBRAvailableUpdates` makes VBR check for updates online, which can take around 15 seconds.
* If the console is already connected in the same PowerShell session, that connection is reused. Otherwise the tool
  connects and disconnects at the end.
* Every collector is isolated. If one fails (missing licence, cmdlet not available on a build, insufficient rights),
  it is listed under *Collection notes and limitations* in the report and the other checks still run.

## Checks

The Veeam Security & Compliance Analyzer results are added as `SCA-xx` findings. When an assessment check covers the
same topic with its own evidence (for example `HST-005` for the firewall), the analyzer result is shown only in the
analyzer table and is not scored twice.

| ID | Default severity | Check |
|---|---|---|
| PLT-001 | Critical | Veeam Backup & Replication version |
| PLT-002 | High | Pending Veeam product updates |
| PLT-003 | High | License validity |
| PLT-004 | Medium | Support contract |
| PLT-005 | Info | Configuration database |
| PLT-006 | Low | Product update checks |
| HST-001 | High | Backup server domain membership |
| HST-002 | High | Operating system version and lifecycle |
| HST-003 | High | Operating system patch level |
| HST-004 | High | Antimalware protection |
| HST-005 | High | Windows Firewall |
| HST-006 | Medium | Remote Desktop |
| HST-007 | High | SMBv1 protocol |
| HST-008 | Medium | SMB signing |
| HST-009 | Medium | Legacy SSL/TLS protocols |
| HST-010 | Medium | LSA protection (RunAsPPL) |
| HST-011 | Low | Credential Guard |
| HST-012 | High | WDigest clear-text credential caching |
| HST-013 | Medium | LLMNR |
| HST-014 | Low | NetBIOS over TCP/IP |
| HST-015 | Medium | Remote Registry service |
| HST-016 | Medium | WinRM service |
| HST-017 | Low | Windows Script Host |
| HST-018 | Low | Web Proxy Auto-Discovery (WPAD) |
| HST-019 | Medium | Local Administrators group |
| HST-020 | Medium | Veeam services account (Veeam ONE services excluded) |
| HST-021 | Medium | Backup server sizing |
| HST-022 | Medium | Local disk free space |
| HST-023 | Low | Pending reboot |
| HST-024 | Low | Secure Boot |
| HST-025 | Low | Disk encryption (BitLocker) |
| HST-026 | Medium | Additional server roles (IIS ignored when Enterprise Manager / Veeam ONE are installed) |
| HST-027 | Low | PowerShell 2.0 engine |
| HST-028 | Medium | Print Spooler service |
| HST-029 | Low | Security event log size |
| ACC-001 | High | Built-in Administrators group with Veeam Backup Administrator role |
| ACC-002 | Low | Veeam role assignments |
| ACC-003 | Medium | Stored credentials password age |
| ACC-004 | Medium | Generic or highly privileged accounts in stored credentials |
| ACC-005 | Medium | Linux host trust policy |
| ACC-006 | Low | Backup server TLS certificate |
| ACC-007 | Info | FIPS-compliant mode |
| ENC-001 | Medium | Backup job encryption (High if targeting object storage) |
| ENC-002 | High | Backup copy job encryption |
| ENC-003 | Low | Network traffic encryption |
| ENC-004 | Medium | Capacity / archive tier encryption |
| ENC-005 | Info | Encryption key management |
| RES-001 | Critical | Immutable or offline backup copy (3-2-1-1-0) |
| RES-002 | High | Backup jobs without any immutable or offline copy (primary, backup copy, capacity tier copy, tape) |
| RES-003 | Medium | Immutability period |
| RES-004 | High | Secondary backup copy (3-2-1 rule) |
| RES-005 | Medium | Backup jobs without a secondary copy |
| RES-006 | Medium | Recovery verification (SureBackup) |
| RES-007 | Medium | Backup health check |
| REP-001 | Medium | Repositories hosted on the backup server |
| REP-002 | High | Unavailable repositories or extents |
| REP-003 | Medium | Repository free space |
| REP-004 | Medium | SMB/NFS share repositories |
| REP-005 | Low | Per-machine backup files |
| REP-006 | Low | Repository concurrent task limit |
| JOB-001 | High | Jobs whose last run failed |
| JOB-002 | Low | Jobs whose last run ended with warnings |
| JOB-003 | Low | Disabled or unscheduled jobs |
| JOB-004 | Medium | Job success rate |
| JOB-005 | Medium | Short retention |
| JOB-006 | Low | Long-term retention (GFS) |
| JOB-007 | Medium | Application-aware processing |
| JOB-008 | High | Enabled jobs that have not run recently |
| MON-001 | Medium | E-mail notifications |
| MON-002 | Low | SMTP connection security |
| MON-003 | Medium | Syslog / SIEM integration |
| MON-004 | Info | SNMP traps |
| MON-005 | Low | Session history retention |
| MON-006 | Low | Space and support notifications |
| MAL-001 | Medium | Inline malware (entropy) analysis |
| MAL-002 | Low | Suspicious file system activity analysis |
| MAL-003 | High | Unresolved malware detection events (last 90 days) |
| MAL-004 | Low | Indicators of compromise detection |
| MAL-005 | Low | Content scanning (YARA / SureBackup scan) |
| CFG-001 | Critical | Configuration backup enabled |
| CFG-002 | High | Configuration backup encryption |
| CFG-003 | High | Configuration backup target location |
| CFG-004 | Medium | Configuration backup last result |
| CFG-005 | Low | Configuration backup restore points |
| INF-001 | Medium | Unavailable managed servers |
| INF-002 | Low | VMware proxies in network mode without SSL |
| INF-003 | Low | Backup server used as data mover |
| INF-004 | Low | Proxy redundancy |

Some checks raise their severity depending on what they find. For example, HST-001 becomes Critical if the backup
server is a domain controller, and PLT-003 becomes Critical if the license has expired.

## Project layout

```
Invoke-VBRAssessment.ps1        entry point
src/Core.ps1                    logging, safe collectors, findings model, score
src/Collect-VBR.ps1             VBR data collection (Veeam PowerShell module)
src/Collect-Host.ps1            Windows host data collection (CIM, registry, Defender, firewall...)
src/Rules.ps1                   rule evaluation (reads only the collected data)
src/Report.ps1                  self-contained HTML report
config/RuleCatalog.psd1         rule metadata: category, severity, reference, EN/IT title, risk, recommendation
config/SecurityAnalyzerMap.psd1 Security & Compliance Analyzer check -> code, EN/IT text, covering rule
config/Strings.psd1             report UI strings EN/IT
templates/TemplateContent.psd1  Word template content EN/IT (aligned with bp.veeam.com)
templates/New-VBRAssessmentTemplate.ps1  builds the .docx templates (no Office needed)
templates/*.docx                generated Word templates
```

### Adding a check

1. Add the entry to `config/RuleCatalog.psd1`, with an ID, category, severity and the `en`/`it` texts (`T` title,
   `D` risk, `R` recommendation).
2. If the data is not collected yet, add it in `Collect-VBR.ps1` or `Collect-Host.ps1`. Wrap it in
   `Invoke-Collector` and return plain `pscustomobject`s, not Veeam objects, so that it serialises to JSON.
3. Add a `Test-Rule '<ID>' { ... }` block in `Rules.ps1`. It must return `New-Result <Status> <Evidence>`, optionally
   with `-Affected` and `-Severity`. Use `-RequiresHost` for OS checks.
4. Test offline against an existing `RawData.json` with `-FromJson`.
5. Add the ID to the `Rules` of the matching section in `templates/TemplateContent.psd1` and rebuild the Word
   templates.

Rules only read the collected data, so they can be developed and tested without access to a VBR server.

### Coding notes

PowerShell variable names are case-insensitive, and `ForEach-Object` / `Where-Object` scriptblocks run in the
caller's scope. Avoid loop variables that collide with outer ones (for example `$m` vs `$M`).

