# VEEAM-pscripts

# ultimojob.ps1
https://blog.tinivelli.com/veeam-ps-gallery-last-backup-796390f8f0fc

# creaPG.ps1
This script Creates a Protection Group with N machines Install Agents (no CBT for Windows) Does not Install Plug-Ins Does not start a rescan/installation Does not perform automatic reboot Usage:

$pwd = Read-Host "Password VBR" -AsSecureString .\Create-VeeamPG.ps1 -PGName "Nome-PG" -Machines "macchina01","macchina02", .... -CredName "dominio\utenza" -VBRServer "ServerVBR" -VBRUser "dominio\veeamadmin" -VBRPassword $pwd

# Get-VB365CertificateReport
Lists the certificates used by the Veeam Backup for Microsoft 365 organizations and reports the expiring ones, with an optional alert email. Meant to run daily as a scheduled task on the VB365 server. Script and documentation: [Get-VB365CertificateReport/](Get-VB365CertificateReport/)

# VeeamLogAnonymizer
Anonymizes a Veeam Backup & Replication support log bundle so it can be analysed with AI tools or forwarded safely. It covers the sensitive data categories listed in Veeam [KB2462](https://www.veeam.com/kb2462): server names, FQDNs, IPs, users, domains, jobs, repositories, VMs, database and SQL instance names, certificate thumbprints, SSH fingerprints, Microsoft 365 tenants, Entra ID identifiers, keys and passwords. It also removes PEM and DER private keys and certificates. It learns the sensitive names from the bundle, replaces them consistently, checks the output for leaks, and can restore the real names in an AI answer. Runs on Windows PowerShell 5.1 or PowerShell 7 with nothing to install. Inspired by Julien Mousqueton's [VeeamLogAnonymizer](https://github.com/JMousqueton/VeeamLogAnonymizer). Script and documentation: [VeeamLogAnonymizer/](VeeamLogAnonymizer/)

# VeeamApplianceAnswerFileGenerator
Single-page web tool that builds the answer files for the unattended installation of the Veeam Software Appliance and Veeam Infrastructure Appliance v13 (`veeam-*-autoinstall.json`, `user-data`, `meta-data`, `network-config`), with live validation against the Veeam documentation, SHA-512 password hashing, MFA QR codes, a `CIDATA` `seed.iso` built in the browser and vSphere guestinfo support. Runs offline in any browser. Page and documentation: [VeeamApplianceAnswerFileGenerator/](VeeamApplianceAnswerFileGenerator/)

# VeeamVBRAssessment
Security and best-practice assessment for Veeam Backup & Replication 13 and later. It runs read-only on the Windows backup server with PowerShell 7 and checks 88 items: immutability and the 3-2-1-1-0 rule job by job, identity and access, encryption, configuration backup, malware detection, monitoring, repositories, jobs and Windows hardening of the backup server. It also includes the results of the built-in Veeam Security & Compliance Analyzer. It produces self-contained HTML reports in English and Italian with a weighted score, priority findings and a configuration inventory, plus a CSV of the findings and the raw data, which can be re-rendered offline. Nothing to install besides the Veeam PowerShell module. Script and documentation: [VeeamVBRAssessment/](VeeamVBRAssessment/)