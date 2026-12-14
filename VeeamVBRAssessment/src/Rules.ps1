# Evaluates the collected data ($Ctx.Data) and produces findings. Rules only read $Ctx.Data, so they can be re-run
# offline against a saved RawData.json.

function Get-RepoProtectionMap {
    param($V)
    $map = @{}
    foreach ($r in @($V.Repositories)) {
        if (-not $r) { continue }
        $map["$($r.Id)"] = [pscustomobject]@{ Name = $r.Name; Kind = 'Repository'; Immutable = ([bool]$r.IsHardened -and [bool]$r.ImmutabilityEnabled); Offline = [bool]$r.IsRotatedDrive; ImmutabilityDays = $r.ImmutabilityDays; CapacityCopy = $false; CapacityImmutable = $false }
    }
    foreach ($o in @($V.ObjectStorageRepositories)) {
        if (-not $o) { continue }
        $map["$($o.Id)"] = [pscustomobject]@{ Name = $o.Name; Kind = 'ObjectStorage'; Immutable = [bool]$o.ImmutabilityEnabled; Offline = $false; ImmutabilityDays = $o.ImmutabilityDays; CapacityCopy = $false; CapacityImmutable = $false }
    }
    foreach ($s in @($V.ScaleOutRepositories)) {
        if (-not $s) { continue }
        $ext = @($s.Extents)
        $extImm = ($ext.Count -gt 0) -and (@($ext | Where-Object { -not ($map["$($_.Id)"] -and $map["$($_.Id)"].Immutable) }).Count -eq 0)
        $capImm = [bool]$s.CapacityTierEnabled -and (@($s.CapacityExtents | Where-Object { $map["$($_.Id)"] -and $map["$($_.Id)"].Immutable }).Count -gt 0)
        $map["$($s.Id)"] = [pscustomobject]@{ Name = $s.Name; Kind = 'SOBR'; Immutable = $extImm; Offline = $false; ImmutabilityDays = $null; CapacityCopy = ([bool]$s.CapacityTierEnabled -and [bool]$s.CapacityCopyPolicy); CapacityImmutable = $capImm }
    }
    return $map
}

function Invoke-AssessmentRules {
    $V = $script:Ctx.Data.Vbr
    $H = $script:Ctx.Data.Host
    # Ages are measured against the collection time, so re-rendering from JSON later gives the same results
    $now = if ($script:Ctx.Meta.CollectedAt) { [datetime]$script:Ctx.Meta.CollectedAt } else { Get-Date }
    $repoMap = Get-RepoProtectionMap $V
    $jobs = @($V.Jobs | Where-Object { $_ })
    $primaryJobs = @($jobs | Where-Object { $_.IsBackup -and -not $_.IsBackupCopy -and -not $_.IsReplica })
    $copyJobs = @($jobs | Where-Object { $_.IsBackupCopy })
    $tapeJobs = @($V.Tape.Jobs | Where-Object { $_ })
    # Jobs whose IsScheduleEnabled flag is reliable (policy/plug-in based jobs keep their schedule elsewhere)
    $schedulableJobs = @($jobs | Where-Object { $_.IsVmJob -or $_.IsBackupCopy -or $_.IsReplica })
    $statsById = @{}; foreach ($s in @($V.SessionStats | Where-Object { $_ })) { $statsById["$($s.JobId)"] = $s }

    # ================================================================== PLATFORM
    Test-Rule 'PLT-001' {
        if (-not $V.Server) { return }
        $ev = "Build $($V.Server.Build)" + $(if ($V.Server.PatchLevel) { ", patch $($V.Server.PatchLevel)" } else { '' })
        if ($V.Server.Major -ge 13) { New-Result Pass $ev } else { New-Result Fail "$ev (< 13)" }
    }
    Test-Rule 'PLT-002' {
        if ($null -eq $V.AvailableUpdates) { return }
        $u = @($V.AvailableUpdates | Where-Object { $_ })
        if ($u.Count -eq 0) { New-Result Pass 'No pending updates reported by Get-VBRAvailableUpdates' }
        else { New-Result Fail "$($u.Count) update(s) available" -Affected ($u | ForEach-Object { "$($_.Name) $($_.Version)".Trim() }) }
    }
    Test-Rule 'PLT-003' {
        $l = $V.License; if (-not $l) { return }
        $ev = "$($l.Edition) / $($l.Type) / status $($l.Status)"
        if ($l.Status -ne 'Valid') { return New-Result Fail $ev -Severity Critical }
        if ($l.ExpirationDate -and ([datetime]$l.ExpirationDate).Year -gt 2000) {
            $days = [int](([datetime]$l.ExpirationDate) - $now).TotalDays
            $ev += ", expires $(([datetime]$l.ExpirationDate).ToString('yyyy-MM-dd')) ($days days)"
            if ($days -lt 0) { return New-Result Fail $ev -Severity Critical }
            if ($days -lt 30) { return New-Result Fail $ev }
            if ($days -lt 90) { return New-Result Warning $ev }
        }
        if ($l.Type -match 'NFR|Evaluation|Trial|Community|Free') { return New-Result Warning "$ev - non-production license type" }
        New-Result Pass $ev
    }
    Test-Rule 'PLT-004' {
        $l = $V.License; if (-not $l) { return }
        if ($l.Type -match 'NFR|Evaluation|Community|Free') { return New-Result Info "License type $($l.Type): no commercial support contract" }
        if (-not $l.SupportExpirationDate -or ([datetime]$l.SupportExpirationDate).Year -lt 2000) { return New-Result Warning "Support ID '$($l.SupportId)', no support expiration date available" }
        $days = [int](([datetime]$l.SupportExpirationDate) - $now).TotalDays
        $ev = "Support ID $($l.SupportId), expires $(([datetime]$l.SupportExpirationDate).ToString('yyyy-MM-dd')) ($days days)"
        if ($days -lt 0) { New-Result Fail $ev } elseif ($days -lt 60) { New-Result Warning $ev } else { New-Result Pass $ev }
    }
    Test-Rule 'PLT-005' {
        $d = $V.Database; if (-not $d) { return }
        $prod = Join-Short ($d.Products | ForEach-Object { "$($_.DisplayName) $($_.DisplayVersion)" })
        $ev = "Engine $($d.Engine), host $($d.Host)$(if($d.Instance){'\' + $d.Instance}), db $($d.Database), local=$($d.IsLocal). $prod"
        if ($d.Engine -eq 'MsSql' -and ($d.Instance -match 'EXPRESS' -or $prod -match 'Express')) { New-Result Warning "$ev - SQL Express edition" -Severity Medium }
        else { New-Result Info $ev }
    }
    Test-Rule 'PLT-006' {
        $u = $V.UpdateOptions; if (-not $u) { return }
        $ev = "Source $($u.SourceRepositoryType), types $($u.UpdatesType), period $($u.AutoUpdatePeriod)"
        if ($u.SourceRepositoryType -match 'None|Disabled' -or $u.UpdatesType -match 'None|Disabled') { New-Result Fail $ev } else { New-Result Pass $ev }
    }

    # ================================================================== HOST
    Test-Rule 'HST-001' -RequiresHost {
        $s = $H.System; if (-not $s) { return }
        if (-not $s.PartOfDomain) { return New-Result Pass "Workgroup '$($s.Domain)'" }
        $sev = if ($s.DomainRole -ge 4) { 'Critical' } else { 'High' }
        $ev = "Joined to domain '$($s.Domain)'" + $(if ($s.DomainRole -ge 4) { ' - the server is a DOMAIN CONTROLLER' } else { ' - confirm whether this is a dedicated management domain' })
        New-Result Warning $ev -Severity $sev
    }
    Test-Rule 'HST-002' -RequiresHost {
        $s = $H.System; if (-not $s) { return }
        $ev = "$($s.OSCaption) build $($s.OSBuild).$($s.UBR)"
        # Server 2016 = 14393 (extended support ends 2027-01-12), 2019 = 17763, 2022 = 20348, 2025 = 26100
        if ($s.OSBuild -lt 14393) { New-Result Fail "$ev - unsupported" -Severity Critical }
        elseif ($s.OSBuild -lt 17763) { New-Result Fail "$ev - Windows Server 2016 extended support ends 2027-01-12" }
        elseif ($s.OSCaption -notmatch 'Server') { New-Result Warning "$ev - client OS" -Severity Medium }
        else { New-Result Pass $ev }
    }
    Test-Rule 'HST-003' -RequiresHost {
        $hf = $H.Hotfixes; if (-not $hf) { return }
        $dates = @($hf.LastInstalled, $(try { [datetime]$hf.WULastSuccess } catch { $null })) | Where-Object { $_ }
        if (-not $dates) { return New-Result Warning 'Unable to determine the last update installation date' }
        $last = ($dates | Sort-Object -Descending | Select-Object -First 1)
        $days = [int]($now - [datetime]$last).TotalDays
        $ev = "Last update installed $(([datetime]$last).ToString('yyyy-MM-dd')) ($days days ago), latest KB $($hf.LastHotFixId)"
        if ($days -gt 90) { New-Result Fail $ev } elseif ($days -gt 45) { New-Result Warning $ev } else { New-Result Pass $ev }
    }
    Test-Rule 'HST-004' -RequiresHost {
        $d = $H.Defender; $av = @($H.AntivirusProducts | Where-Object { $_ })
        $third = Join-Short ($av | ForEach-Object { "$($_.DisplayName) ($($_.State))" })
        if ($d -and $d.Available -and $d.RealTimeProtectionEnabled) {
            $ev = "Microsoft Defender real-time ON, mode $($d.AMRunningMode), tamper protection $($d.IsTamperProtected), signatures $($d.SignatureAgeDays) days old"
            if ($d.SignatureAgeDays -gt 7) { return New-Result Warning "$ev - outdated signatures" }
            return New-Result Pass $ev
        }
        if ($av.Count -gt 0 -and @($av | Where-Object State -eq 'Running').Count -gt 0) { return New-Result Pass "Third-party protection detected: $third" }
        $ev = if ($d -and $d.Available) { "Defender real-time protection is OFF (mode $($d.AMRunningMode))" } else { 'No Defender status available and no known third-party AV/EDR service detected' }
        New-Result Fail $ev
    }
    Test-Rule 'HST-005' -RequiresHost {
        $fw = @($H.Firewall | Where-Object { $_ }); if (-not $fw) { return }
        $off = @($fw | Where-Object { -not $_.Enabled })
        $ev = ($fw | ForEach-Object { "$($_.Profile)=$(if($_.Enabled){'On'}else{'Off'})" }) -join ', '
        if ($off.Count) { New-Result Fail $ev -Affected ($off.Profile) } else { New-Result Pass $ev }
    }
    Test-Rule 'HST-006' -RequiresHost {
        $r = $H.RDP; if (-not $r) { return }
        if (-not $r.Enabled) { return New-Result Pass 'Remote Desktop connections are denied' }
        $ev = "RDP enabled on port $($r.Port), NLA required=$($r.NLARequired)"
        if (-not $r.NLARequired) { New-Result Fail "$ev - NLA not required" -Severity High } else { New-Result Fail $ev }
    }
    Test-Rule 'HST-007' -RequiresHost {
        $s = $H.Smb; if (-not $s) { return }
        $ev = "SMB1 server enabled=$($s.SMB1ServerEnabled), SMB1Protocol feature state=$($s.SMB1FeatureInstallState)"
        if ($s.SMB1ServerEnabled -or $s.SMB1FeatureInstallState -eq 1) { New-Result Fail $ev } else { New-Result Pass $ev }
    }
    Test-Rule 'HST-008' -RequiresHost {
        $s = $H.Smb; if (-not $s) { return }
        $ev = "Server signing required=$($s.ServerSigningRequired), client signing required=$($s.ClientSigningRequired), server encryption=$($s.ServerEncryptData)"
        if (-not $s.ServerSigningRequired) { New-Result Fail $ev } elseif (-not $s.ClientSigningRequired) { New-Result Warning $ev } else { New-Result Pass $ev }
    }
    Test-Rule 'HST-009' -RequiresHost {
        $t = @($H.Tls | Where-Object { $_ }); if (-not $t) { return }
        $bad = @($t | Where-Object { $_.Protocol -in 'SSL 2.0', 'SSL 3.0', 'TLS 1.0', 'TLS 1.1' -and $_.EffectiveEnabled })
        $ev = ($t | ForEach-Object { "$($_.Protocol)=$(if($_.EffectiveEnabled){'On'}else{'Off'})$(if($null -eq $_.EnabledValue){'(default)'})" }) -join ', '
        if ($bad.Count) { New-Result Fail $ev -Affected $bad.Protocol } else { New-Result Pass $ev }
    }
    Test-Rule 'HST-010' -RequiresHost {
        $l = $H.Lsa; if (-not $l) { return }
        if ($l.LsaProtected) { New-Result Pass "RunAsPPL=$($l.RunAsPPL)" } else { New-Result Fail "RunAsPPL=$(if($null -eq $l.RunAsPPL){'not set'}else{$l.RunAsPPL})" }
    }
    Test-Rule 'HST-011' -RequiresHost {
        $l = $H.Lsa; if (-not $l) { return }
        if ($l.CredentialGuardRunning) { New-Result Pass 'Credential Guard running' }
        elseif ($l.CredentialGuardConfigured) { New-Result Warning 'Credential Guard configured but not running' }
        else { New-Result Fail 'Credential Guard not configured' }
    }
    Test-Rule 'HST-012' -RequiresHost {
        $l = $H.Lsa; if (-not $l) { return }
        $ev = "WDigest UseLogonCredential=$(if($null -eq $l.WDigestUseLogonCred){'not set (default 0)'}else{$l.WDigestUseLogonCred})"
        if ($l.WDigestSafe) { New-Result Pass $ev } else { New-Result Fail $ev }
    }
    Test-Rule 'HST-013' -RequiresHost {
        $n = $H.NameResolution; if (-not $n) { return }
        if ($n.LLMNRDisabled) { New-Result Pass 'EnableMulticast=0' } else { New-Result Fail 'LLMNR not disabled by policy (EnableMulticast not 0)' }
    }
    Test-Rule 'HST-014' -RequiresHost {
        $n = $H.NameResolution; if (-not $n) { return }
        $bad = @($n.NetBiosAdapters | Where-Object { $_.TcpipNetbiosOptions -ne 2 })
        if ($bad.Count -eq 0) { New-Result Pass 'NetBIOS disabled on all IP-enabled adapters' }
        else { New-Result Fail "$($bad.Count) adapter(s) with NetBIOS enabled or DHCP-controlled" -Affected ($bad | ForEach-Object { "$($_.Adapter) [$($_.IP)] option=$($_.TcpipNetbiosOptions)" }) }
    }
    $svcRule = {
        param($Name)
        $s = @($H.Services | Where-Object Name -eq $Name) | Select-Object -First 1
        if (-not $s) { return New-Result Pass "Service $Name not present" }
        $ev = "$Name state=$($s.State), start=$($s.StartMode)"
        if ($s.StartMode -eq 'Disabled') { New-Result Pass $ev } elseif ($s.State -eq 'Running') { New-Result Fail $ev } else { New-Result Warning $ev }
    }
    Test-Rule 'HST-015' -RequiresHost { & $svcRule 'RemoteRegistry' }
    Test-Rule 'HST-016' -RequiresHost { & $svcRule 'WinRM' }
    Test-Rule 'HST-017' -RequiresHost {
        $w = $H.ScriptHost; if (-not $w) { return }
        if ($w.Disabled) { New-Result Pass 'Windows Script Host Enabled=0' } else { New-Result Fail "Windows Script Host enabled (value: $(if($null -eq $w.EnabledValue){'not set'}else{$w.EnabledValue}))" }
    }
    Test-Rule 'HST-018' -RequiresHost {
        $n = $H.NameResolution; if (-not $n) { return }
        if ($n.WpadDisabled) { New-Result Pass 'WinHttpAutoProxySvc disabled' } else { New-Result Fail "WinHttpAutoProxySvc start type: $($n.WpadServiceStart)" }
    }
    Test-Rule 'HST-019' -RequiresHost {
        $m = @($H.LocalAdmins | Where-Object { $_ }); if (-not $m) { return }
        $domainGroups = @($m | Where-Object { $_.Class -eq 'Group' -and $_.Member -match 'Domain Admins|Enterprise Admins|Domain Users|Authenticated Users|Everyone' })
        $ev = "$($m.Count) member(s)"
        if ($domainGroups.Count) { New-Result Fail "$ev, including broad domain groups" -Affected ($m.Member) }
        elseif ($m.Count -gt 4) { New-Result Warning $ev -Affected ($m.Member) }
        else { New-Result Pass $ev -Affected ($m.Member) }
    }
    Test-Rule 'HST-020' -RequiresHost {
        # Veeam ONE services require a service account by design and are excluded
        $all = @($H.VeeamServices | Where-Object { $_.Name -like 'Veeam*' })
        $one = @($all | Where-Object { $_.DisplayName -match 'Veeam ONE|Veeam Analytics' -or $_.PathName -match '\\Veeam ONE\\' })
        $svc = @($all | Where-Object { $_ -notin $one })
        if (-not $svc) { return }
        $custom = @($svc | Where-Object { $_.StartName -and $_.StartName -notmatch '^(LocalSystem|NT AUTHORITY\\(SYSTEM|LocalService|NetworkService)|NT SERVICE\\.*)$' })
        if ($custom.Count) { New-Result Fail "$($custom.Count) Veeam service(s) run under a custom account" -Affected ($custom | ForEach-Object { "$($_.Name) -> $($_.StartName)" }) }
        else { New-Result Pass ("$($svc.Count) Veeam B&R services run under built-in accounts" + $(if ($one.Count) { " ($($one.Count) Veeam ONE services excluded)" } else { '' })) }
    }
    Test-Rule 'HST-021' -RequiresHost {
        $s = $H.System; if (-not $s) { return }
        $ev = "$($s.CPUCores) cores / $($s.LogicalCPUs) logical CPUs, $($s.RAMGB) GB RAM, $(if($s.IsVirtual){'virtual'}else{'physical'}) ($($s.Manufacturer) $($s.Model))"
        $dbLocal = $V.Database -and $V.Database.IsLocal
        if ($s.LogicalCPUs -lt 4 -or $s.RAMGB -lt 8) { New-Result Fail $ev }
        elseif ($dbLocal -and $s.RAMGB -lt 16) { New-Result Warning "$ev - local configuration database, 16 GB+ recommended" }
        else { New-Result Pass $ev }
    }
    Test-Rule 'HST-022' -RequiresHost {
        $vol = @($H.Volumes | Where-Object { $_ }); if (-not $vol) { return }
        $low = @($vol | Where-Object { $_.FreePct -lt 15 -or $_.FreeGB -lt 20 })
        $ev = ($vol | ForEach-Object { "$($_.Drive) $($_.FreeGB)/$($_.SizeGB) GB free ($($_.FreePct)%)" }) -join '; '
        if ($low | Where-Object { $_.Drive -eq $(if ($H.System.SystemDrive) { $H.System.SystemDrive } else { $env:SystemDrive }) }) { New-Result Fail $ev -Affected $low.Drive }
        elseif ($low.Count) { New-Result Warning $ev -Affected $low.Drive }
        else { New-Result Pass $ev }
    }
    Test-Rule 'HST-023' -RequiresHost {
        $p = $H.PendingReboot; if (-not $p) { return }
        if ($p.Pending) { New-Result Fail "Pending reboot: $($p.Reasons -join ', '); uptime $($H.System.UptimeDays) days" } else { New-Result Pass "No pending reboot; uptime $($H.System.UptimeDays) days" }
    }
    Test-Rule 'HST-024' -RequiresHost {
        $s = $H.SecureBoot; if (-not $s) { return }
        if ($s.Enabled) { New-Result Pass 'Secure Boot enabled' } elseif (-not $s.Supported) { New-Result Fail 'Secure Boot not supported or legacy BIOS boot' } else { New-Result Fail 'Secure Boot disabled' }
    }
    Test-Rule 'HST-025' -RequiresHost {
        $b = $H.BitLocker; if (-not $b) { return }
        if (-not $b.FeatureInstalled) { return New-Result Fail 'BitLocker feature not installed' }
        $sysDrive = if ($H.System.SystemDrive) { $H.System.SystemDrive } else { $env:SystemDrive }
        $sys = @($b.Volumes) | Where-Object Drive -eq $sysDrive | Select-Object -First 1
        if ($sys -and $sys.ProtectionStatus -eq 1) { New-Result Pass "BitLocker protection on $($env:SystemDrive)" }
        else { New-Result Fail "OS volume $($env:SystemDrive) not protected by BitLocker" }
    }
    Test-Rule 'HST-026' -RequiresHost {
        $f = @($H.Features | Where-Object { $_ }); if ($null -eq $H.Features) { return }
        $risky = @($f | Where-Object { $_.Name -match '^(Active Directory Domain Services|DNS Server|DHCP Server|Web Server \(IIS\)|Hyper-V|Remote Desktop Services|Remote Desktop Session Host|Active Directory Certificate Services|Print and Document Services|File Server Resource Manager|Windows Server Update Services|Fax Server)$' })
        # IIS is expected when Enterprise Manager or Veeam ONE is co-located
        $veeamWeb = @($H.VeeamServices | Where-Object { $_.Name -eq 'VeeamEnterpriseManagerSvc' -or $_.DisplayName -match 'Veeam ONE' }).Count -gt 0
        $note = ''
        if ($veeamWeb -and ($risky.Name -contains 'Web Server (IIS)')) { $risky = @($risky | Where-Object Name -ne 'Web Server (IIS)'); $note = ' (IIS excluded: used by Enterprise Manager / Veeam ONE)' }
        if ($risky.Count) { New-Result Fail "$($risky.Count) additional role(s) installed$note" -Affected $risky.Name } else { New-Result Pass "No additional infrastructure roles detected$note" }
    }
    Test-Rule 'HST-027' -RequiresHost {
        $p = $H.PowerShellV2; if (-not $p) { return }
        if ($p.Installed) { New-Result Fail 'Windows PowerShell 2.0 engine installed' } else { New-Result Pass 'PowerShell 2.0 engine not installed' }
    }
    Test-Rule 'HST-028' -RequiresHost { & $svcRule 'Spooler' }
    Test-Rule 'HST-029' -RequiresHost {
        $l = @($H.AuditPolicy | Where-Object Log -eq 'Security') | Select-Object -First 1; if (-not $l) { return }
        $ev = "Security log max size $($l.MaxSizeMB) MB, mode $($l.Mode)"
        if ($l.MaxSizeMB -lt 256) { New-Result Fail $ev } elseif ($l.MaxSizeMB -lt 1024) { New-Result Warning $ev } else { New-Result Pass $ev }
    }

    # ================================================================== ACCESS
    Test-Rule 'ACC-001' {
        $r = @($V.Roles | Where-Object { $_ }); if (-not $r) { return }
        $b = @($r | Where-Object { $_.Name -match '^BUILTIN\\Administrators$|\\Administrators$' -and $_.Role -match 'Admin' })
        if ($b.Count) { New-Result Fail "Role '$($b[0].RoleName)' assigned to $($b[0].Name)" } else { New-Result Pass 'BUILTIN\Administrators has no Veeam role' }
    }
    Test-Rule 'ACC-002' {
        $r = @($V.Roles | Where-Object { $_ }); if (-not $r) { return }
        $admins = @($r | Where-Object { $_.Role -match 'BackupAdmin|Administrator' })
        $users = @($admins | Where-Object { $_.Type -eq 'User' })
        $generic = @($r | Where-Object { $_.Name -match '\\(administrator|admin|veeam|backup|svc[_-]?veeam)$' })
        $ev = "$($r.Count) assignment(s): $($admins.Count) Backup Administrator ($($users.Count) individual user accounts)"
        $aff = $r | ForEach-Object { "$($_.Name) [$($_.Type)] -> $($_.RoleName)" }
        if ($admins.Count -gt 5 -or $generic.Count) { New-Result Warning ($ev + $(if ($generic.Count) { "; generic accounts: $(Join-Short $generic.Name)" })) -Affected $aff }
        else { New-Result Info $ev -Affected $aff }
    }
    Test-Rule 'ACC-003' {
        $c = @($V.Credentials | Where-Object { $_ }); if (-not $c) { return }
        $old = @($c | Where-Object { $_.AgeDays -gt 365 } | Sort-Object AgeDays -Descending)
        $ev = "$($old.Count) of $($c.Count) stored credentials not changed for more than 365 days"
        if ($old.Count) { New-Result Fail $ev -Affected ($old | ForEach-Object { "$($_.UserName)$(if($_.Description){' - ' + $_.Description}) ($($_.AgeDays) d)" }) } else { New-Result Pass $ev }
    }
    Test-Rule 'ACC-004' {
        $c = @($V.Credentials | Where-Object { $_ }); if (-not $c) { return }
        $gen = @($c | Where-Object { $_.UserName -match '(^|\\|@)(administrator|admin|root|sa|domain ?admin)($|@)' -or $_.UserName -match '^administrator@vsphere\.local$' })
        $ev = "$($gen.Count) credential(s) use built-in / generic privileged accounts"
        if ($gen.Count) { New-Result Fail $ev -Affected ($gen | ForEach-Object { "$($_.UserName)$(if($_.Description){' - ' + $_.Description})" }) } else { New-Result Pass $ev }
    }
    Test-Rule 'ACC-005' {
        $s = $V.Security; if (-not $s) { return }
        if (-not $s.LinuxHostPolicy) { return }
        if ($s.LinuxHostPolicy -match '^All$|AcceptAll|TrustAll') { New-Result Fail "Linux host policy: $($s.LinuxHostPolicy) (all fingerprints trusted automatically)" }
        else { New-Result Pass "Linux host policy: $($s.LinuxHostPolicy)" }
    }
    Test-Rule 'ACC-006' {
        $s = $V.Security; if (-not $s -or -not $s.CertSubject) { return }
        $ev = "Subject '$($s.CertSubject)', issuer '$($s.CertIssuer)'"
        if ($s.CertNotAfter) {
            $days = [int](([datetime]$s.CertNotAfter) - $now).TotalDays
            $ev += ", expires $(([datetime]$s.CertNotAfter).ToString('yyyy-MM-dd')) ($days days)"
            if ($days -lt 30) { return New-Result Fail $ev -Severity High }
            if ($days -lt 90) { return New-Result Fail $ev -Severity Medium }
        }
        if ($s.CertSelfSigned) { New-Result Warning "$ev - self-signed" } else { New-Result Pass $ev }
    }
    Test-Rule 'ACC-007' {
        $s = $V.Security; if (-not $s) { return }
        New-Result Info "FIPS-compliant mode enabled=$($s.FipsCompliantModeEnabled); audit logs in '$($s.AuditLogsPath)'"
    }

    # ================================================================== ENCRYPT
    Test-Rule 'ENC-001' {
        $j = @($primaryJobs); if (-not $j) { return }
        $plain = @($j | Where-Object { -not $_.Encrypted })
        $toCloud = @($plain | Where-Object { $repoMap[$_.TargetRepoId] -and $repoMap[$_.TargetRepoId].Kind -ne 'Repository' -and $repoMap[$_.TargetRepoId].Kind -eq 'ObjectStorage' })
        $ev = "$($plain.Count) of $($j.Count) backup jobs without storage encryption"
        if ($plain.Count -eq 0) { return New-Result Pass $ev }
        $sev = if ($toCloud.Count) { 'High' } else { 'Medium' }
        New-Result Fail $ev -Severity $sev -Affected ($plain | ForEach-Object { "$($_.Name) -> $($_.TargetRepoName)" })
    }
    Test-Rule 'ENC-002' {
        if ($copyJobs.Count -eq 0) { return New-Result NA 'No backup copy jobs' }
        $plain = @($copyJobs | Where-Object { -not $_.Encrypted })
        $ev = "$($plain.Count) of $($copyJobs.Count) backup copy jobs without encryption"
        if ($plain.Count) { New-Result Fail $ev -Affected ($plain | ForEach-Object { "$($_.Name) -> $($_.TargetRepoName)" }) } else { New-Result Pass $ev }
    }
    Test-Rule 'ENC-003' {
        $r = @($V.TrafficRules | Where-Object { $_ }); if ($null -eq $V.TrafficRules) { return }
        $enc = @($r | Where-Object EncryptionEnabled)
        $lan = @($enc | Where-Object { $_.Target -notmatch '^Internet$' })
        $ev = "$($r.Count) rule(s), $($enc.Count) with encryption: " + (Join-Short ($r | ForEach-Object { "$($_.Name) [$($_.Source) -> $($_.Target)] enc=$($_.EncryptionEnabled)" }) 5)
        if ($lan.Count) { New-Result Pass $ev } elseif ($enc.Count) { New-Result Warning "$ev - only Internet traffic is encrypted" } else { New-Result Fail $ev }
    }
    Test-Rule 'ENC-004' {
        $s = @($V.ScaleOutRepositories | Where-Object { $_.CapacityTierEnabled -or $_.ArchiveTierEnabled })
        if (-not $s) { return New-Result NA 'No scale-out repositories with capacity/archive tier' }
        $bad = @($s | Where-Object { ($_.CapacityTierEnabled -and -not $_.CapacityEncrypted) -or ($_.ArchiveTierEnabled -and -not $_.ArchiveEncrypted) })
        if ($bad.Count) { New-Result Fail "$($bad.Count) SOBR(s) with unencrypted capacity/archive tier" -Affected ($bad | ForEach-Object { "$($_.Name): capacity enc=$($_.CapacityEncrypted), archive enc=$($_.ArchiveEncrypted)" }) }
        else { New-Result Pass "$($s.Count) SOBR(s) with encrypted capacity/archive tiers" }
    }
    Test-Rule 'ENC-005' {
        $k = @($V.EncryptionKeys | Where-Object { $_ }); $kms = @($V.KmsServers | Where-Object { $_ })
        New-Result Info "$($k.Count) encryption key(s) ($(@($k | Where-Object IsKms).Count) KMS-based), $($kms.Count) KMS server(s) configured"
    }

    # ================================================================== RESILIENCE
    $jobProtection = @{}
    foreach ($j in $primaryJobs) {
        $t = $repoMap[$j.TargetRepoId]
        $copyTargets = @($copyJobs | Where-Object { $_.LinkedJobIds -contains $j.Id })
        $inTape = @($tapeJobs | Where-Object { $_.SourceJobIds -contains $j.Id })
        $copyImm = @($copyTargets | Where-Object { $repoMap[$_.TargetRepoId] -and ($repoMap[$_.TargetRepoId].Immutable -or $repoMap[$_.TargetRepoId].CapacityImmutable -or $repoMap[$_.TargetRepoId].Offline) })
        $jobProtection[$j.Id] = [pscustomobject]@{
            PrimaryImmutable = [bool]($t -and ($t.Immutable -or $t.Offline))
            CapacityCopy     = [bool]($t -and $t.CapacityCopy)
            CapacityCopyImm  = [bool]($t -and $t.CapacityCopy -and $t.CapacityImmutable)
            CopyJobs         = $copyTargets.Count
            CopyImmutable    = $copyImm.Count -gt 0
            Tape             = $inTape.Count -gt 0
        }
    }
    Test-Rule 'RES-001' {
        $immRepos = @($repoMap.Values | Where-Object { $_.Immutable -or $_.CapacityImmutable -or $_.Offline })
        $tape = @($V.Tape.Libraries | Where-Object { $_ }).Count
        $ev = "Immutable/offline repositories: $(if($immRepos){Join-Short $immRepos.Name}else{'none'}); tape libraries: $tape"
        if ($immRepos.Count -or $tape) { New-Result Pass $ev } else { New-Result Fail $ev }
    }
    Test-Rule 'RES-002' {
        if (-not $primaryJobs) { return }
        $exposed = @($primaryJobs | Where-Object { $p = $jobProtection[$_.Id]; -not ($p.PrimaryImmutable -or $p.CapacityCopyImm -or $p.CopyImmutable -or $p.Tape) })
        $ev = "$($exposed.Count) of $($primaryJobs.Count) backup jobs have no immutable or offline copy"
        if ($exposed.Count) { New-Result Fail $ev -Affected ($exposed | ForEach-Object { "$($_.Name) -> $($_.TargetRepoName)" }) } else { New-Result Pass $ev }
    }
    Test-Rule 'RES-003' {
        $imm = @($repoMap.Values | Where-Object { $_.Immutable -and $null -ne $_.ImmutabilityDays })
        if (-not $imm) { return New-Result NA 'No immutable repositories' }
        $short = @($imm | Where-Object { [int]$_.ImmutabilityDays -lt 7 })
        $ev = Join-Short ($imm | ForEach-Object { "$($_.Name)=$($_.ImmutabilityDays)d" })
        if ($short.Count) { New-Result Fail $ev -Affected ($short | ForEach-Object { "$($_.Name) ($($_.ImmutabilityDays) days)" }) } else { New-Result Pass $ev }
    }
    Test-Rule 'RES-004' {
        $capCopy = @($V.ScaleOutRepositories | Where-Object { $_.CapacityTierEnabled -and $_.CapacityCopyPolicy })
        $ev = "Backup copy jobs: $($copyJobs.Count); SOBR capacity tier in copy mode: $($capCopy.Count); tape jobs: $($tapeJobs.Count)"
        if ($copyJobs.Count + $capCopy.Count + $tapeJobs.Count -gt 0) { New-Result Pass $ev } else { New-Result Fail $ev }
    }
    Test-Rule 'RES-005' {
        if (-not $primaryJobs) { return }
        $single = @($primaryJobs | Where-Object { $p = $jobProtection[$_.Id]; -not ($p.CopyJobs -or $p.CapacityCopy -or $p.Tape) })
        $ev = "$($single.Count) of $($primaryJobs.Count) backup jobs have no secondary copy (backup copy, capacity tier copy or tape)"
        if ($single.Count) { New-Result Fail $ev -Affected ($single | ForEach-Object { "$($_.Name) -> $($_.TargetRepoName)" }) } else { New-Result Pass $ev }
    }
    Test-Rule 'RES-006' {
        $sb = @($V.SureBackupJobs | Where-Object { $_ })
        $sbIds = @($sb | ForEach-Object { $_.Id })
        $sess = @($V.SureBackupSessions | Where-Object { $_ -and $_.JobId -in $sbIds })
        $ev = "$($sb.Count) SureBackup job(s), $($sess.Count) session(s) in the last $($script:Ctx.Meta.SessionDays) days"
        if ($sb.Count -eq 0) { New-Result Fail $ev } elseif ($sess.Count -eq 0) { New-Result Warning "$ev - no recent runs" } else { New-Result Pass $ev -Affected ($sb | ForEach-Object { "$($_.Name) ($($_.LastResult))" }) }
    }
    Test-Rule 'RES-007' {
        $j = @($jobs | Where-Object { ($_.IsBackup -or $_.IsBackupCopy) -and $null -ne $_.HealthCheck -and $_.JobType -notmatch '^Ep|Vmb|Unstructured' })
        if (-not $j) { return }
        $no = @($j | Where-Object { -not $_.HealthCheck })
        $ev = "$($no.Count) of $($j.Count) jobs without periodic health check"
        if ($no.Count) { New-Result Fail $ev -Affected $no.Name } else { New-Result Pass $ev }
    }

    # ================================================================== REPO
    $repos = @($V.Repositories | Where-Object { $_ })
    $usedRepoIds = @($jobs | ForEach-Object { $_.TargetRepoId }) + @($V.ConfigBackup.RepositoryId) | Where-Object { $_ } | Sort-Object -Unique
    Test-Rule 'REP-001' {
        if (-not $repos) { return }
        $local = @($repos | Where-Object { $_.OnBackupServer -and $_.Id -in $usedRepoIds })
        $jobsOnLocal = @($jobs | Where-Object { $_.TargetRepoId -in $local.Id })
        $ev = "$($local.Count) repository(ies) on the backup server in use by $($jobsOnLocal.Count) job(s)"
        if ($jobsOnLocal.Count) { New-Result Fail $ev -Affected ($local | ForEach-Object { "$($_.Name) ($($_.Path))" }) }
        elseif ($local.Count) { New-Result Warning "$ev (configuration backup only)" -Severity Low -Affected $local.Name }
        else { New-Result Pass $ev }
    }
    Test-Rule 'REP-002' {
        $bad = @($repos | Where-Object IsUnavailable) + @($V.ScaleOutRepositories | ForEach-Object { $s = $_; $_.Extents | Where-Object { $_.Status -and $_.Status -notmatch 'Normal|Ordinal|Available' } | ForEach-Object { "$($s.Name) / $($_.Name) [$($_.Status)]" } })
        if ($bad.Count) { New-Result Fail "$($bad.Count) unavailable repository(ies)/extent(s)" -Affected ($bad | ForEach-Object { if ($_ -is [string]) { $_ } else { $_.Name } }) }
        else { New-Result Pass 'All repositories available' }
    }
    Test-Rule 'REP-003' {
        $sized = @($repos | Where-Object { $null -ne $_.FreePct -and $_.TotalGB -gt 0 })
        if (-not $sized) { return }
        $crit = @($sized | Where-Object { $_.FreePct -lt 10 }); $low = @($sized | Where-Object { $_.FreePct -ge 10 -and $_.FreePct -lt 20 })
        $aff = @($crit + $low | ForEach-Object { "$($_.Name): $($_.FreeGB)/$($_.TotalGB) GB free ($($_.FreePct)%)" })
        if ($crit.Count) { New-Result Fail "$($crit.Count) repository(ies) below 10% free" -Affected $aff }
        elseif ($low.Count) { New-Result Warning "$($low.Count) repository(ies) below 20% free" -Affected $aff }
        else { New-Result Pass 'All repositories have at least 20% free space' }
    }
    Test-Rule 'REP-004' {
        $sh = @($repos | Where-Object IsShare)
        if ($sh.Count) { New-Result Fail "$($sh.Count) SMB/NFS repository(ies)" -Affected ($sh | ForEach-Object { "$($_.Name) ($($_.Path))" }) } else { New-Result Pass 'No SMB/NFS share repositories' }
    }
    Test-Rule 'REP-005' {
        $bad = @($repos | Where-Object { -not $_.PerMachine -and -not $_.IsDedupStorage }) + @($V.ScaleOutRepositories | Where-Object { $_ -and -not $_.UsePerVMBackupFiles })
        if ($bad.Count) { New-Result Fail "$($bad.Count) repository(ies) without per-machine backup files" -Affected $bad.Name } else { New-Result Pass 'Per-machine backup files enabled everywhere' }
    }
    Test-Rule 'REP-006' {
        $bad = @($repos | Where-Object TaskLimitUnlimited)
        if ($bad.Count) { New-Result Fail "$($bad.Count) repository(ies) with unlimited concurrent tasks" -Affected $bad.Name } else { New-Result Pass 'Task limits configured on all repositories' }
    }

    # ================================================================== JOBS
    Test-Rule 'JOB-001' {
        if (-not $jobs) { return New-Result NA 'No jobs' }
        $f = @($jobs | Where-Object { $_.LastResult -eq 'Failed' })
        if ($f.Count) { New-Result Fail "$($f.Count) job(s) failed on last run" -Affected ($f | ForEach-Object { "$($_.Name) ($(if($_.LastRun){([datetime]$_.LastRun).ToString('yyyy-MM-dd HH:mm')}))" }) } else { New-Result Pass 'No job failed on its last run' }
    }
    Test-Rule 'JOB-002' {
        if (-not $jobs) { return }
        $w = @($jobs | Where-Object { $_.LastResult -eq 'Warning' })
        if ($w.Count) { New-Result Fail "$($w.Count) job(s) ended with warnings" -Affected $w.Name } else { New-Result Pass 'No job ended with warnings' }
    }
    Test-Rule 'JOB-003' {
        if (-not $schedulableJobs) { return }
        $d = @($schedulableJobs | Where-Object { -not $_.Enabled })
        if ($d.Count) { New-Result Warning "$($d.Count) of $($schedulableJobs.Count) VM/copy/replica jobs disabled or unscheduled" -Affected $d.Name } else { New-Result Pass 'All VM, copy and replica jobs are enabled' }
    }
    Test-Rule 'JOB-004' {
        $st = @($V.SessionStats | Where-Object { $null -ne $_.SuccessRate })
        if (-not $st) { return New-Result NA 'No sessions in the analysis period' }
        $tot = ($st | Measure-Object Sessions -Sum).Sum; $failed = ($st | Measure-Object Failed -Sum).Sum
        $rate = if ($tot) { [math]::Round(100 * ($tot - $failed) / $tot, 1) } else { 100 }
        $bad = @($st | Where-Object { $_.SuccessRate -lt 95 } | Sort-Object SuccessRate)
        $ev = "Overall: $rate% of $tot sessions without failures in the last $($script:Ctx.Meta.SessionDays) days"
        if ($rate -lt 90) { New-Result Fail $ev -Affected ($bad | ForEach-Object { "$($_.JobName): $($_.SuccessRate)% ($($_.Failed) failed / $($_.Sessions))" }) }
        elseif ($bad.Count) { New-Result Warning $ev -Affected ($bad | ForEach-Object { "$($_.JobName): $($_.SuccessRate)% ($($_.Failed) failed / $($_.Sessions))" }) }
        else { New-Result Pass $ev }
    }
    Test-Rule 'JOB-005' {
        $j = @($primaryJobs | Where-Object { $_.RetentionValue })
        if (-not $j) { return }
        $short = @($j | Where-Object { [int]$_.RetentionValue -lt 7 -and -not $_.GFSEnabled })
        if ($short.Count) { New-Result Fail "$($short.Count) job(s) keep fewer than 7 restore points/days without GFS" -Affected ($short | ForEach-Object { "$($_.Name): $($_.RetentionValue) $($_.RetentionType)" }) }
        else { New-Result Pass "All $($j.Count) jobs keep at least 7 restore points/days or use GFS" }
    }
    Test-Rule 'JOB-006' {
        if (-not $jobs) { return }
        $g = @($jobs | Where-Object GFSEnabled)
        if ($g.Count) { New-Result Pass "$($g.Count) job(s) with GFS retention" -Affected ($g | ForEach-Object { "$($_.Name) $($_.GFS)".Trim() }) } else { New-Result Fail 'No job uses GFS (long-term) retention' }
    }
    Test-Rule 'JOB-007' {
        $vm = @($jobs | Where-Object { $_.IsVmJob -and $null -ne $_.AppAware })
        if (-not $vm) { return New-Result NA 'No VM backup jobs' }
        $no = @($vm | Where-Object { -not $_.AppAware })
        if ($no.Count) { New-Result Warning "$($no.Count) of $($vm.Count) VM jobs without application-aware processing (verify whether they protect applications)" -Affected $no.Name }
        else { New-Result Pass "Application-aware processing enabled on all $($vm.Count) VM jobs" }
    }
    Test-Rule 'JOB-008' {
        $en = @($schedulableJobs | Where-Object Enabled); if (-not $en) { return }
        $stale = @($en | Where-Object { -not $_.LastRun -or ($now - [datetime]$_.LastRun).TotalDays -gt 7 })
        if (-not $stale.Count) { return New-Result Pass "All $($en.Count) enabled jobs ran in the last 7 days" }
        $veryStale = @($stale | Where-Object { -not $_.LastRun -or ($now - [datetime]$_.LastRun).TotalDays -gt 31 })
        $aff = $stale | ForEach-Object { "$($_.Name): last run $(if($_.LastRun){([datetime]$_.LastRun).ToString('yyyy-MM-dd')}else{'never'})" }
        if ($veryStale.Count) { New-Result Fail "$($veryStale.Count) enabled job(s) not run for more than 31 days" -Affected $aff } else { New-Result Warning "$($stale.Count) enabled job(s) not run in the last 7 days (weekly/monthly schedule?)" -Affected $aff }
    }

    # ================================================================== MONITOR
    Test-Rule 'MON-001' {
        $m = $V.Mail; if (-not $m) { return }
        if ($m.Enabled -and $m.SmtpServer) { New-Result Pass "SMTP $($m.SmtpServer):$($m.Port) -> $($m.Recipient); success/warning/failure = $($m.NotifyOnSuccess)/$($m.NotifyOnWarning)/$($m.NotifyOnFailure)" }
        else { New-Result Fail 'Global e-mail notifications not configured' }
    }
    Test-Rule 'MON-002' {
        $m = $V.Mail; if (-not $m) { return }
        if (-not $m.Enabled) { return New-Result NA 'E-mail notifications disabled' }
        if ($m.SSLEnabled) { New-Result Pass "TLS enabled ($($m.SmtpServer):$($m.Port))" } else { New-Result Fail "TLS not enabled ($($m.SmtpServer):$($m.Port), auth=$($m.AuthEnabled))" }
    }
    Test-Rule 'MON-003' {
        if ($null -eq $V.Syslog -and ($script:Ctx.Errors | Where-Object Section -like '*syslog*')) { return }
        $s = @($V.Syslog | Where-Object { $_ })
        if ($s.Count) { New-Result Pass "$($s.Count) syslog server(s)" -Affected ($s | ForEach-Object { "$($_.Server):$($_.Port) $($_.Protocol)" }) } else { New-Result Fail 'No syslog server configured' }
    }
    Test-Rule 'MON-004' {
        $s = $V.Snmp; if (-not $s) { return }
        New-Result Info "$(@($s.Receivers | Where-Object { $_ }).Count) SNMP receiver(s)"
    }
    Test-Rule 'MON-005' {
        $h = $V.History; if (-not $h) { return }
        if ($h.KeepAllSessions) { return New-Result Pass 'All sessions are kept' }
        if ($h.RetentionLimitWeeks -lt 13) { New-Result Fail "Session history kept for $($h.RetentionLimitWeeks) weeks" } else { New-Result Pass "Session history kept for $($h.RetentionLimitWeeks) weeks" }
    }
    Test-Rule 'MON-006' {
        $g = $V.GlobalNotifications; if (-not $g) { return }
        $ev = "Repository space threshold $($g.StorageSpaceThresholdEnabled) ($($g.StorageSpaceThreshold)%), datastore threshold $($g.DatastoreSpaceThresholdEnabled) ($($g.DatastoreSpaceThreshold)%), support expiration $($g.NotifyOnSupportExpiration)"
        if ($g.StorageSpaceThresholdEnabled -and $g.NotifyOnSupportExpiration) { New-Result Pass $ev } else { New-Result Fail $ev }
    }

    # ================================================================== MALWARE
    Test-Rule 'MAL-001' {
        $m = $V.Malware; if (-not $m) { return }
        $ev = "Inline scan=$($m.InlineMalwareScanEnabled), sensitivity=$($m.Sensitivity), engine=$($m.DetectionEngine)"
        if (-not $m.InlineMalwareScanEnabled) { New-Result Fail $ev }
        elseif ($m.Sensitivity -match 'Low') { New-Result Warning "$ev - low sensitivity" }
        else { New-Result Pass $ev }
    }
    Test-Rule 'MAL-002' {
        $m = $V.Malware; if (-not $m) { return }
        if ($m.GuestIndexScanEnabled) { New-Result Pass 'File system activity (guest index) analysis enabled' } else { New-Result Fail 'File system activity (guest index) analysis disabled' }
    }
    Test-Rule 'MAL-003' {
        if ($null -eq $V.MalwareEvents) { return }
        $open = @($V.MalwareEvents | Where-Object { $_ -and $_.State -notmatch 'FalsePositive|Clean|Resolved|Closed' -and $_.Status -notmatch 'Clean' })
        $all = @($V.MalwareEvents | Where-Object { $_ })
        $ev = "$($all.Count) event(s) in the last 90 days, $($open.Count) unresolved"
        if ($open.Count) { New-Result Fail $ev -Affected ($open | ForEach-Object { "$(([datetime]$_.DetectionTime).ToString('yyyy-MM-dd')) $($_.ObjectName): $($_.Type)/$($_.Status) - $($_.Message)" }) }
        else { New-Result Pass $ev }
    }
    Test-Rule 'MAL-004' {
        $m = $V.Malware; if (-not $m -or $null -eq $m.UseIndicatorsOfCompromiseEnabled) { return }
        if ($m.UseIndicatorsOfCompromiseEnabled) { New-Result Pass 'IoC detection enabled' } else { New-Result Fail 'IoC detection disabled' }
    }
    Test-Rule 'MAL-005' {
        $y = @($V.YaraRules | Where-Object { $_ }); $sb = @($V.SureBackupJobs | Where-Object { $_ })
        $scans = @($V.SureBackupSessions | Where-Object { $_ -and $_.Name -match 'Scan' })
        $ev = "$($y.Count) YARA rule(s), $($sb.Count) SureBackup job(s), $($scans.Count) backup scan session(s) in the last $($script:Ctx.Meta.SessionDays) days"
        if ($sb.Count -or ($y.Count -and $scans.Count)) { New-Result Pass $ev } elseif ($y.Count -or $scans.Count) { New-Result Warning "$ev - ad-hoc scans only, no scheduled verification" } else { New-Result Fail $ev }
    }

    # ================================================================== CONFIG
    $cb = $V.ConfigBackup
    Test-Rule 'CFG-001' {
        if (-not $cb) { return }
        if ($cb.Enabled) { New-Result Pass "Enabled, schedule $($cb.Schedule), target '$($cb.RepositoryName)'" } else { New-Result Fail 'Configuration backup disabled' }
    }
    Test-Rule 'CFG-002' {
        if (-not $cb) { return }
        if ($cb.Encrypted) { New-Result Pass 'Encryption enabled' } else { New-Result Fail 'Encryption disabled: stored credentials are not included in the backup' }
    }
    Test-Rule 'CFG-003' {
        if (-not $cb -or -not $cb.RepositoryId) { return }
        $t = $repoMap[$cb.RepositoryId]
        $local = ($cb.RepositoryHostId -and $cb.RepositoryHostId -eq "$($V.Server.LocalhostId)")
        $ev = "Target '$($cb.RepositoryName)'" + $(if ($t -and $t.Immutable) { ' (immutable)' } else { '' })
        if ($local) { New-Result Fail "$ev is hosted on the backup server" } else { New-Result Pass $ev }
    }
    Test-Rule 'CFG-004' {
        if (-not $cb -or -not $cb.Enabled) { return }
        $ev = "Last result $($cb.LastResult)" + $(if ($cb.LastRun) { ", last run $(([datetime]$cb.LastRun).ToString('yyyy-MM-dd HH:mm'))" } else { '' })
        if ($cb.LastResult -eq 'Failed') { New-Result Fail $ev }
        elseif ($cb.LastRun -and ($now - [datetime]$cb.LastRun).TotalDays -gt 7) { New-Result Fail "$ev - older than 7 days" }
        elseif ($cb.LastResult -eq 'Warning') { New-Result Warning $ev }
        else { New-Result Pass $ev }
    }
    Test-Rule 'CFG-005' {
        if (-not $cb -or -not $cb.Enabled) { return }
        if ($cb.RestorePointsToKeep -lt 10) { New-Result Fail "$($cb.RestorePointsToKeep) restore points" } else { New-Result Pass "$($cb.RestorePointsToKeep) restore points" }
    }

    # ================================================================== INFRA
    Test-Rule 'INF-001' {
        $s = @($V.ManagedServers | Where-Object { $_ }); if (-not $s) { return }
        $u = @($s | Where-Object IsUnavailable)
        if ($u.Count) { New-Result Fail "$($u.Count) of $($s.Count) managed servers unavailable" -Affected ($u | ForEach-Object { "$($_.Name) [$($_.Type)]" }) } else { New-Result Pass "All $($s.Count) managed servers available" }
    }
    Test-Rule 'INF-002' {
        $p = @($V.Proxies | Where-Object { $_.Kind -eq 'VMware' -and -not $_.IsDisabled })
        if (-not $p) { return New-Result NA 'No VMware proxies' }
        $nbd = @($p | Where-Object { ($_.TransportMode -match 'Nbd' -or $_.FailoverToNetwork) -and -not $_.UseSsl })
        if ($nbd.Count) { New-Result Fail "$($nbd.Count) VMware proxy(ies) can use NBD without encryption" -Affected ($nbd | ForEach-Object { "$($_.Name) mode=$($_.TransportMode) failover=$($_.FailoverToNetwork)" }) }
        else { New-Result Pass 'NBD traffic encrypted or not used' }
    }
    Test-Rule 'INF-003' {
        $p = @($V.Proxies | Where-Object { $_ -and -not $_.IsDisabled })
        if (-not $p) { return }
        $local = @($p | Where-Object { $_.IsVbrProxy -or ($V.Server.LocalhostId -and $_.HostId -eq $V.Server.LocalhostId) })
        $repoLocal = @($repos | Where-Object { $_.OnBackupServer -and $_.Id -in $usedRepoIds })
        if ($local.Count -and $p.Count -gt $local.Count) { New-Result Warning "Backup server is an active proxy alongside $($p.Count - $local.Count) other proxy(ies)" -Affected $local.Name }
        elseif ($local.Count) { New-Result Warning 'The backup server is the only data mover (proxy): acceptable only in small environments' -Affected $local.Name }
        else { New-Result Pass 'Backup server not used as a proxy' }
    }
    Test-Rule 'INF-004' {
        $p = @($V.Proxies | Where-Object { $_ -and -not $_.IsDisabled -and $_.Kind -in 'VMware', 'Hyper-V' })
        if (-not $p) { return New-Result NA 'No hypervisor proxies' }
        $groups = $p | Group-Object Kind
        $single = @($groups | Where-Object Count -lt 2)
        $ev = ($groups | ForEach-Object { "$($_.Name)=$($_.Count)" }) -join ', '
        if ($single.Count) { New-Result Fail $ev -Affected $single.Name } else { New-Result Pass $ev }
    }

    # ================================================================== SECURITY & COMPLIANCE ANALYZER
    Add-SecurityAnalyzerFindings
}

function Add-SecurityAnalyzerFindings {
    $sca = $script:Ctx.Data.Vbr.SecurityAnalyzer
    if (-not $sca) { return }
    $existing = @{}; foreach ($f in $script:Ctx.Findings) { $existing[$f.Id] = $true }
    foreach ($r in @($sca.Results | Where-Object { $_ })) {
        $m = $script:ScaMap[$r.Type]
        if ($m -and $m.CoveredBy -and $existing[$m.CoveredBy]) { continue }
        $status = switch -Regex ($r.Status) { '^Ok$|Passed' { 'Pass' } 'Violation|Failed' { 'Fail' } 'Suppress' { 'Info' } default { 'Warning' } }
        $title = Split-CamelCase $r.Type
        $text = if ($m) { @{ en = @{ T = $m.en.T; D = 'Check performed by the Veeam Security & Compliance Analyzer built into VBR.'; R = $m.en.R }; it = @{ T = $m.it.T; D = 'Controllo eseguito dal Security & Compliance Analyzer integrato in VBR.'; R = $m.it.R } } }
        else { @{ en = @{ T = $title; D = 'Check performed by the Veeam Security & Compliance Analyzer built into VBR.'; R = 'See the Security & Compliance Analyzer documentation for this check.' }; it = @{ T = $title; D = 'Controllo eseguito dal Security & Compliance Analyzer integrato in VBR.'; R = 'Consultare la documentazione del Security & Compliance Analyzer per questo controllo.' } } }
        $ev = "Analyzer status: $($r.Status)" + $(if ($r.Note) { " - $($r.Note)" } else { '' })
        Add-Finding -Id $(if ($m -and $m.Code) { $m.Code } else { "SCA-$($r.Type)" }) -Status $status -Evidence $ev -Severity $(if ($m) { $m.Severity } else { 'Medium' }) -Category $(if ($m) { $m.Category } else { 'SCA' }) `
            -Text $text -Reference 'https://helpcenter.veeam.com/docs/backup/vsphere/best_practices_analyzer.html' -Source 'SecurityAnalyzer'
    }
}











