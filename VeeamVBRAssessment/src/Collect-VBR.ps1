# Collects configuration data from Veeam Backup & Replication (v13+) through the Veeam PowerShell module. Read-only,
# except Start-VBRSecurityComplianceAnalyzer, which only refreshes the built-in analyzer results.

function Get-Prop {
    # Returns the first non-null property among the given names (handles schema differences between builds).
    param($Object, [string[]]$Names)
    if ($null -eq $Object) { return $null }
    foreach ($n in $Names) {
        $p = $Object.PSObject.Properties[$n]
        if ($p) { try { $v = $p.Value; if ($null -ne $v) { return $v } } catch { } }
    }
    return $null
}

function Invoke-Try { param([scriptblock]$Script, $Default = $null) try { $r = & $Script; if ($null -eq $r) { $Default } else { $r } } catch { $Default } }

function Get-EnabledFlag {
    # Normalises values that may be bool, a "True"/"False" string or an options object with .Enabled
    param($Value)
    if ($null -eq $Value) { return $false }
    if ($Value -is [bool]) { return $Value }
    $e = Get-Prop $Value @('Enabled', 'IsEnabled')
    if ($null -ne $e) { return [bool]$e }
    return ("$Value" -eq 'True')
}

function Get-VBRData {
    param([int]$SessionDays = 30, [switch]$RunSecurityAnalyzer, [switch]$IsLocal)

    $v = [ordered]@{}

    # ---------------------------------------------------------------- Backup server / version
    $v.Server = Invoke-Collector 'VBR: server info' {
        $info = Get-VBRBackupServerInfo
        $sess = Get-VBRServerSession
        $lh = Invoke-Try { Get-VBRLocalhost }
        $build = "$($info.Build)"
        [pscustomobject]@{
            Name         = "$($info.Name)"
            LocalhostName = "$($lh.Name)"
            LocalhostId  = "$($lh.Id)"
            Build        = $build
            Major        = Invoke-Try { ([version]$build).Major } 0
            PatchLevel   = "$($info.PatchLevel)"
            ConnectedAs  = "$($sess.User)"
            Port         = "$($sess.Port)"
            ModuleVersion = "$((Get-Module Veeam.Backup.PowerShell).Version)"
        }
    }

    if ($IsLocal) {
        $v.Database = Invoke-Collector 'VBR: configuration database (registry)' {
            $base = 'HKLM:\SOFTWARE\Veeam\Veeam Backup and Replication\DatabaseConfigurations'
            $active = (Get-ItemProperty -LiteralPath $base -ErrorAction Stop).SqlActiveConfiguration
            $cfg = Get-ItemProperty -LiteralPath (Join-Path $base $active) -ErrorAction SilentlyContinue
            $dbHost = Get-Prop $cfg @('SqlHostName', 'SqlServerName')
            [pscustomobject]@{
                Engine    = "$active"
                Host      = "$dbHost"
                Instance  = "$(Get-Prop $cfg @('SqlInstanceName'))"
                Port      = "$(Get-Prop $cfg @('SqlHostPort'))"
                Database  = "$(Get-Prop $cfg @('SqlDatabaseName'))"
                IsLocal   = ("$dbHost" -in @('localhost', '127.0.0.1', '.', $env:COMPUTERNAME) -or "$dbHost" -like "$env:COMPUTERNAME.*")
                Products  = @(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
                        Where-Object { $_.DisplayName -match '^PostgreSQL \d+$|^Microsoft SQL Server \d{4} \(64-bit\)$' } |
                        Select-Object -Unique DisplayName, DisplayVersion)
            }
        }
        $v.InstalledVeeamProducts = Invoke-Collector 'VBR: installed Veeam products' {
            @(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
                    Where-Object { $_.DisplayName -match 'Veeam' } | Sort-Object DisplayName -Unique | Select-Object DisplayName, DisplayVersion)
        }
    }

    # ---------------------------------------------------------------- License
    $v.License = Invoke-Collector 'VBR: license' {
        $l = Get-VBRInstalledLicense
        $inst = Invoke-Try { $l.InstanceLicenseSummary }
        [pscustomobject]@{
            Status                = "$($l.Status)"
            Type                  = "$($l.Type)"
            Edition               = "$($l.Edition)"
            LicensedTo            = "$($l.LicensedTo)"
            ExpirationDate        = $l.ExpirationDate
            SupportId             = "$($l.SupportId)"
            SupportExpirationDate = $l.SupportExpirationDate
            AutoUpdateEnabled     = $l.AutoUpdateEnabled
            CloudConnect          = "$($l.CloudConnect)"
            LicensedInstances     = Get-Prop $inst @('LicensedInstancesNumber')
            UsedInstances         = Get-Prop $inst @('UsedInstancesNumber')
        }
    }

    # ---------------------------------------------------------------- Security options / certificate
    $v.Security = Invoke-Collector 'VBR: security options' {
        $s = Get-VBRSecurityOptions
        $c = Invoke-Try { Get-VBRBackupServerCertificate }
        $hp = Invoke-Try { Get-VBRLinuxTrustedHostPolicy }
        [pscustomobject]@{
            FipsCompliantModeEnabled = $s.FipsCompliantModeEnabled
            AuditLogsPath            = "$($s.AuditLogsPath)"
            CompressOldAuditLogs     = $s.CompressOldAuditLogs
            LinuxHostPolicy          = "$($hp.Type)"
            TrustedHostsCount        = Get-Prop $s @('TrustedHosts')
            CertSubject              = "$($c.SubjectName)"
            CertIssuer               = "$($c.IssuerName)"
            CertNotAfter             = $c.NotAfter
            CertNotBefore            = $c.NotBefore
            CertThumbprint           = "$($c.Thumbprint)"
            CertSelfSigned           = ("$($c.SubjectName)" -eq "$($c.IssuerName)")
        }
    }

    # ---------------------------------------------------------------- Security & Compliance Analyzer
    $v.SecurityAnalyzer = Invoke-Collector 'VBR: Security & Compliance Analyzer' {
        $ran = $false; $runAt = $null; $runError = $null
        if ($RunSecurityAnalyzer) {
            try {
                Write-Log '  Running Security & Compliance Analyzer (read-only scan)...'
                $session = Start-VBRSecurityComplianceAnalyzer -Wait
                $ran = $true; $runAt = Get-Date
            }
            catch { $runError = $_.Exception.Message; Write-Log "  Analyzer run failed: $runError" 'WARN' }
        }
        $items = ConvertTo-FlatArray (Get-VBRSecurityComplianceAnalyzerResults)
        [pscustomobject]@{
            Ran      = $ran
            RunAt    = $runAt
            RunError = $runError
            Results  = @($items | ForEach-Object { [pscustomobject]@{ Type = "$($_.Type)"; Status = "$($_.Status)"; Note = "$($_.Note)" } })
        }
    }

    # ---------------------------------------------------------------- Identity & access
    $v.Roles = Invoke-Collector 'VBR: user role assignments' {
        @(ConvertTo-FlatArray (Get-VBRUserRoleAssignment) | ForEach-Object {
                [pscustomobject]@{ Name = "$($_.Name)"; Type = "$($_.Type)"; Role = "$($_.Role)"; RoleName = "$($_.RoleEntity)" }
            })
    }

    $v.Credentials = Invoke-Collector 'VBR: credentials (metadata only)' {
        $now = (Get-Date).ToUniversalTime()
        @(ConvertTo-FlatArray (Get-VBRCredentials) | ForEach-Object {
                $chg = Get-Prop $_ @('ChangeTimeUtc')
                [pscustomobject]@{
                    Name          = "$($_.Name)"
                    UserName      = "$($_.UserName)"
                    Description   = "$($_.Description)"
                    ChangeTimeUtc = $chg
                    AgeDays       = if ($chg -and $chg.Year -gt 2000) { [int]($now - $chg).TotalDays } else { $null }
                    Kind          = $_.GetType().Name
                }
            })
    }

    # ---------------------------------------------------------------- Encryption
    $v.EncryptionKeys = Invoke-Collector 'VBR: encryption keys' {
        @(ConvertTo-FlatArray (Get-VBREncryptionKey) | ForEach-Object {
                [pscustomobject]@{ Id = "$($_.Id)"; Description = "$($_.Description)"; ModifiedUtc = Get-Prop $_ @('ModificationDateUtc'); IsKms = Get-Prop $_ @('IsKmsKey') }
            })
    }
    $v.KmsServers = Invoke-Collector 'VBR: KMS servers' {
        @(ConvertTo-FlatArray (Get-VBRKMSServer) | ForEach-Object { [pscustomobject]@{ Name = "$($_.Name)"; Description = "$($_.Description)" } })
    }
    $v.TrafficRules = Invoke-Collector 'VBR: network traffic rules' {
        @(ConvertTo-FlatArray (Get-VBRNetworkTrafficRule) | ForEach-Object {
                [pscustomobject]@{
                    Name              = "$($_.Name)"
                    Source            = (("$($_.SourceIPStart)", "$($_.SourceIPEnd)") | Where-Object { $_ }) -join ' - '
                    Target            = (("$($_.TargetIPStart)", "$($_.TargetIPEnd)") | Where-Object { $_ }) -join ' - '
                    EncryptionEnabled = [bool]$_.EncryptionEnabled
                    ThrottlingEnabled = [bool]$_.ThrottlingEnabled
                    Throttling        = if ($_.ThrottlingEnabled) { "$($_.ThrottlingValue) $($_.ThrottlingUnit)" } else { '' }
                }
            })
    }

    # ---------------------------------------------------------------- Configuration backup
    $v.ConfigBackup = Invoke-Collector 'VBR: configuration backup' {
        $cb = Get-VBRConfigurationBackupJob
        $repo = $cb.Repository
        $lastRun = Invoke-Try { ([Veeam.Backup.Core.CBackupJob]::Get([guid]"$($cb.Id)")).FindLastSession().CreationTime }
        [pscustomobject]@{
            Enabled             = [bool]$cb.Enabled
            Target              = "$($cb.Target)"
            RepositoryId        = "$(Get-Prop $repo @('Id'))"
            RepositoryName      = "$(Get-Prop $repo @('Name'))"
            RepositoryHostId    = "$(Get-Prop $repo @('HostId'))"
            RestorePointsToKeep = $cb.RestorePointsToKeep
            Encrypted           = Get-EnabledFlag $cb.EncryptionOptions
            Schedule            = "$($cb.ScheduleOptions)"
            LastResult          = "$($cb.LastResult)"
            LastState           = "$($cb.LastState)"
            LastRun             = $lastRun
            NextRun             = $cb.NextRun
        }
    }

    # ---------------------------------------------------------------- Notifications / monitoring
    $v.Mail = Invoke-Collector 'VBR: e-mail notifications' {
        $m = Get-VBRMailNotificationConfiguration
        [pscustomobject]@{
            Enabled = [bool]$m.Enabled; SmtpServer = "$($m.SmtpServer)"; Port = $m.Port; SSLEnabled = [bool]$m.SSLEnabled
            AuthEnabled = [bool]$m.AuthEnabled; Sender = "$($m.Sender)"; Recipient = "$($m.Recipient)"
            NotifyOnSuccess = $m.NotifyOnSuccess; NotifyOnWarning = $m.NotifyOnWarning; NotifyOnFailure = $m.NotifyOnFailure
            AIGenerated = Get-Prop $m @('AIGenerated')
        }
    }
    $v.Syslog = Invoke-Collector 'VBR: syslog' {
        $s = $null
        try { $s = ConvertTo-FlatArray (Get-VBRSyslogServer -ErrorAction Stop) } catch { if ($_.Exception.Message -notmatch 'No syslog') { throw } }
        @($s | ForEach-Object { [pscustomobject]@{ Server = "$(Get-Prop $_ @('ServerHost','Server','Name'))"; Port = "$(Get-Prop $_ @('Port'))"; Protocol = "$(Get-Prop $_ @('Protocol','TransportProtocol'))" } })
    }
    $v.Snmp = Invoke-Collector 'VBR: SNMP' {
        $s = Get-VBRSNMPOptions
        [pscustomobject]@{ Receivers = @(ConvertTo-FlatArray $s.Receiver | ForEach-Object { "$_" }) }
    }
    $v.GlobalNotifications = Invoke-Collector 'VBR: global notification options' { Get-VBRGlobalNotificationOptions | Select-Object * }
    $v.History = Invoke-Collector 'VBR: session history retention' { Get-VBRHistoryOptions | Select-Object KeepAllSessions, RetentionLimitWeeks }
    $v.UpdateOptions = Invoke-Collector 'VBR: update options' {
        $u = Get-VBRGeneralUpdateOptions
        [pscustomobject]@{ SourceRepositoryType = "$($u.SourceRepositoryType)"; AutoUpdatePeriod = $u.AutoUpdatePeriod; UpdatesType = "$($u.UpdatesType)" }
    }
    $v.AvailableUpdates = Invoke-Collector 'VBR: available updates' {
        @(ConvertTo-FlatArray (Get-VBRAvailableUpdates) | ForEach-Object {
                [pscustomobject]@{ Name = "$(Get-Prop $_ @('Name','DisplayName','Title'))"; Version = "$(Get-Prop $_ @('Version','Build'))"; Type = "$(Get-Prop $_ @('Type','UpdateType','Severity'))" }
            })
    }

    # ---------------------------------------------------------------- Malware detection
    $v.Malware = Invoke-Collector 'VBR: malware detection options' {
        $m = Get-VBRMalwareDetectionOptions
        [pscustomobject]@{
            InlineMalwareScanEnabled          = [bool]$m.InlineMalwareScanEnabled
            Sensitivity                       = "$($m.Sensitivity)"
            GuestIndexScanEnabled             = [bool]$m.GuestIndexScanEnabled
            UseIndicatorsOfCompromiseEnabled  = Get-Prop $m @('UseIndicatorsOfCompromiseEnabled')
            UpdateExtensionsListPeriodically  = Get-Prop $m @('UpdateExtensionsListPeriodically')
            QuickBackupOnExternalEventEnabled = Get-Prop $m @('QuickBackupOnExternalEventEnabled')
            DetectionEngine                   = "$(Get-Prop $m @('DetectionEngine'))"
            ScanArchives                      = Get-Prop $m @('ScanArchives')
            StartThreatHunterAfterDetection   = Get-Prop $m @('StartThreatHunterAfterDetection')
            NotificationsConfigured           = ($null -ne $m.NotificationOptions -and "$($m.NotificationOptions)" -ne '')
        }
    }
    $v.MalwareEvents = Invoke-Collector 'VBR: malware detection events' {
        $since = (Get-Date).AddDays(-90)
        @(ConvertTo-FlatArray (Get-VBRMalwareDetectionEvent) | Where-Object { $_.DetectionTime -ge $since -or $_.CreationTime -ge $since } | ForEach-Object {
                [pscustomobject]@{
                    ObjectName = "$($_.ObjectName)"; DetectionTime = $_.DetectionTime; Type = "$($_.Type)"; Source = "$($_.Source)"
                    State = "$($_.State)"; Status = "$($_.Status)"; Message = "$($_.Message)"
                }
            } | Sort-Object DetectionTime -Descending)
    }
    $v.YaraRules = Invoke-Collector 'VBR: YARA rules' { @(ConvertTo-FlatArray (Get-VBRYARARule) | ForEach-Object { "$(Get-Prop $_ @('Name','FileName'))" }) }

    # ---------------------------------------------------------------- Managed servers / proxies
    $v.ManagedServers = Invoke-Collector 'VBR: managed servers' {
        @(ConvertTo-FlatArray (Get-VBRServer) | ForEach-Object {
                [pscustomobject]@{ Id = "$($_.Id)"; Name = "$($_.Name)"; Type = "$($_.Type)"; Description = "$($_.Description)"; IsUnavailable = [bool]$_.IsUnavailable; ApiVersion = "$($_.ApiVersion)"; ParentId = "$($_.ParentId)" }
            })
    }
    $v.Proxies = Invoke-Collector 'VBR: backup proxies' {
        $list = [System.Collections.Generic.List[object]]::new()
        foreach ($p in (ConvertTo-FlatArray (Get-VBRViProxy))) {
            $list.Add([pscustomobject]@{ Name = "$($p.Name)"; Kind = 'VMware'; Host = "$($p.Host.Name)"; HostId = "$($p.HostId)"; MaxTasks = $p.MaxTasksCount; TransportMode = "$($p.TransportMode)"; UseSsl = [bool]$p.UseSsl; FailoverToNetwork = [bool]$p.FailoverToNetwork; IsDisabled = [bool]$p.IsDisabled; IsVbrProxy = [bool]$p.IsVbrProxy })
        }
        foreach ($p in (ConvertTo-FlatArray (Invoke-Try { Get-VBRHvProxy }))) {
            $list.Add([pscustomobject]@{ Name = "$($p.Name)"; Kind = 'Hyper-V'; Host = "$(Get-Prop $p.Host @('Name'))"; HostId = "$(Get-Prop $p @('HostId'))"; MaxTasks = Get-Prop $p @('MaxTasksCount', 'MaxTasks'); TransportMode = "$(Get-Prop $p @('Type','Mode'))"; UseSsl = $null; FailoverToNetwork = $null; IsDisabled = [bool](Get-Prop $p @('IsDisabled')); IsVbrProxy = $false })
        }
        foreach ($p in (ConvertTo-FlatArray (Invoke-Try { Get-VBRNASProxyServer }))) {
            $list.Add([pscustomobject]@{ Name = "$(Get-Prop $p.Server @('Name'))"; Kind = 'File/NAS'; Host = "$(Get-Prop $p.Server @('Name'))"; HostId = "$(Get-Prop $p.Server @('Id'))"; MaxTasks = Get-Prop $p @('ConcurrentTaskNumber', 'MaxTasksCount'); TransportMode = ''; UseSsl = $null; FailoverToNetwork = $null; IsDisabled = $false; IsVbrProxy = $false })
        }
        foreach ($p in (ConvertTo-FlatArray (Invoke-Try { Get-VBRCDPProxy }))) {
            $list.Add([pscustomobject]@{ Name = "$(Get-Prop $p.Server @('Name'))"; Kind = 'CDP'; Host = "$(Get-Prop $p.Server @('Name'))"; HostId = "$(Get-Prop $p.Server @('Id'))"; MaxTasks = $null; TransportMode = ''; UseSsl = $null; FailoverToNetwork = $null; IsDisabled = [bool](Get-Prop $p @('IsDisabled')); IsVbrProxy = $false })
        }
        $list.ToArray()
    }

    # ---------------------------------------------------------------- Repositories
    $v.ObjectStorageRepositories = Invoke-Collector 'VBR: object storage repositories' {
        @(ConvertTo-FlatArray (Get-VBRObjectStorageRepository) | ForEach-Object {
                [pscustomobject]@{
                    Id                  = "$($_.Id)"
                    Name                = "$($_.Name)"
                    Type                = "$($_.Type)"
                    Endpoint            = "$(Get-Prop $_ @('ServicePoint','AmazonS3Folder','AzureBlobFolder'))"
                    Folder              = "$(Get-Prop $_ @('AmazonS3Folder','AzureBlobFolder','Folder'))"
                    ImmutabilityEnabled = [bool](Get-Prop $_ @('BackupImmutabilityEnabled', 'ImmutabilityEnabled'))
                    ImmutabilityDays    = Get-Prop $_ @('ImmutabilityPeriod')
                    ImmutabilityMode    = "$(Get-Prop $_ @('ImmutabilityMode'))"
                    SizeLimitEnabled    = Get-Prop $_ @('SizeLimitEnabled')
                    SizeLimitGB         = Get-Prop $_ @('SizeLimit')
                    MaxTasks            = Get-Prop $_ @('MaxConcurrentTasksCount')
                    ConnectionType      = "$(Get-Prop $_ @('ConnectionType'))"
                    Gateways            = @(ConvertTo-FlatArray (Get-Prop $_ @('GatewayServer')) | ForEach-Object { "$($_.Name)" })
                    ReadOnly            = Get-Prop $_ @('ReadOnlyModeEnabled')
                }
            })
    }

    $v.ScaleOutRepositories = Invoke-Collector 'VBR: scale-out repositories' {
        @(ConvertTo-FlatArray (Get-VBRBackupRepository -ScaleOut) | ForEach-Object {
                $sobr = $_
                $ext = @(ConvertTo-FlatArray (Invoke-Try { Get-VBRRepositoryExtent -Repository $sobr }))
                $cap = @(ConvertTo-FlatArray (Get-Prop $sobr @('CapacityExtents', 'CapacityExtent')))
                [pscustomobject]@{
                    Id                     = "$($sobr.Id)"
                    Name                   = "$($sobr.Name)"
                    PolicyType             = "$($sobr.PolicyType)"
                    UsePerVMBackupFiles    = [bool]$sobr.UsePerVMBackupFiles
                    Extents                = @($ext | ForEach-Object { [pscustomobject]@{ Id = "$($_.Id)"; Name = "$($_.Name)"; Status = "$($_.Status)" } })
                    CapacityTierEnabled    = [bool]$sobr.EnableCapacityTier
                    CapacityCopyPolicy     = [bool]$sobr.CapacityTierCopyPolicyEnabled
                    CapacityMovePolicy     = [bool]$sobr.CapacityTierMovePolicyEnabled
                    OperationalRestoreDays = $sobr.OperationalRestorePeriod
                    CapacityEncrypted      = [bool]$sobr.EncryptionEnabled
                    CapacityExtents        = @($cap | ForEach-Object { $r = Get-Prop $_ @('Repository'); [pscustomobject]@{ Id = "$(Get-Prop $r @('Id'))"; Name = "$(Get-Prop $r @('Name'))" } })
                    ArchiveTierEnabled     = [bool]$sobr.ArchiveTierEnabled
                    ArchiveEncrypted       = [bool]$sobr.ArchiveTierEncryptionEnabled
                    ArchiveExtent          = "$(Get-Prop (Get-Prop $sobr @('ArchiveExtent')) @('Name'))"
                }
            })
    }

    $v.Repositories = Invoke-Collector 'VBR: backup repositories' {
        $localId = "$($v.Server.LocalhostId)"
        @(ConvertTo-FlatArray (Get-VBRBackupRepository) | ForEach-Object {
                $r = $_
                $c = Invoke-Try { $r.GetContainer() }
                $total = ConvertTo-Bytes (Get-Prop $c @('CachedTotalSpace'))
                $free = ConvertTo-Bytes (Get-Prop $c @('CachedFreeSpace'))
                $imm = Invoke-Try { $r.GetImmutabilitySettings() }
                $type = "$($r.Type)"
                $hardened = [bool](Get-Prop $r @('IsLinuxHardened')) -or $type -match 'Hardened'
                $opts = $r.Options
                [pscustomobject]@{
                    Id                  = "$($r.Id)"
                    Name                = "$($r.Name)"
                    Type                = $type
                    Host                = "$(Invoke-Try { $r.GetHost().Name })"
                    HostId              = "$($r.HostId)"
                    Path                = "$($r.FriendlyPath)"
                    IsHardened          = $hardened
                    ImmutabilityEnabled = [bool](Get-Prop $imm @('IsEnabled'))
                    ImmutabilityDays    = Get-Prop $imm @('IntervalDays')
                    IsShare             = [bool](Invoke-Try { $r.IsCifsShareOrNfs() } ($type -match 'Cifs|Smb|Nfs'))
                    IsDedupStorage      = [bool]$r.IsDedupStorage
                    IsRotatedDrive      = [bool]$r.IsRotatedDriveRepository
                    TotalGB             = ConvertTo-GB $total
                    FreeGB              = ConvertTo-GB $free
                    FreePct             = if ($total) { [math]::Round(100 * $free / $total, 1) } else { $null }
                    MaxTasks            = Get-Prop $opts @('MaxTaskCount')
                    TaskLimitUnlimited  = [bool](Get-Prop $opts @('IsTaskCountUnlim'))
                    PerMachine          = [bool](Get-Prop $opts @('OneBackupFilePerVm'))
                    IsUnavailable       = [bool]$r.IsUnavailable
                    OnBackupServer      = ($localId -and "$($r.HostId)" -eq $localId)
                    VersionOfCreation   = "$($r.VersionOfCreation)"
                }
            })
    }

    # ---------------------------------------------------------------- Jobs
    $v.Jobs = Invoke-Collector 'VBR: jobs' {
        $list = [System.Collections.Generic.List[object]]::new()
        foreach ($j in (ConvertTo-FlatArray (Get-VBRJob -WarningAction SilentlyContinue))) {
            $o = Invoke-Try { $j.GetOptions() }
            $st = Get-Prop $o @('BackupStorageOptions')
            $gen = Get-Prop $o @('GenerationPolicy')
            $tgtRepo = Invoke-Try { $j.GetTargetRepository() }
            $last = Invoke-Try { $j.FindLastSession() }
            $vss = Invoke-Try { $j.GetVssOptions() }
            $jobType = "$($j.JobType)"
            $typeText = "$($j.TypeToString)"
            $gfs = @()
            if ($gen) {
                if ($gen.GFSWeeklyBackupsEnabled) { $gfs += "W$($gen.GFSWeeklyBackups)" }
                if ($gen.GFSMonthlyBackupsEnabled) { $gfs += "M$($gen.GFSMonthlyBackups)" }
                if ($gen.GFSQuarterlyBackupsEnabled) { $gfs += "Q$($gen.GFSQuarterlyBackups)" }
                if ($gen.GFSYearlyBackupsEnabled) { $gfs += "Y$($gen.GFSYearlyBackups)" }
            }
            $retType = "$(Get-Prop $st @('RetentionType'))"
            $retValue = if ($retType -eq 'Days') { Get-Prop $st @('RetainDaysToKeep') } else { Get-Prop $st @('RetainCycles') }
            if ($gen -and "$($gen.RetentionPolicyType)" -ne '' -and $jobType -match 'BackupSync|BackupCopy') { $retValue = Get-Prop $gen @('SimpleRetentionRestorePoints') }
            $objCount = Invoke-Try { @($j.GetObjectsInJob()).Count }
            $list.Add([pscustomobject]@{
                    Id                 = "$($j.Id)"
                    Name               = "$($j.Name)"
                    Description        = "$($j.Description)"
                    JobType            = $jobType
                    TypeText           = $typeText
                    Platform           = "$($j.BackupPlatform)"
                    IsBackup           = [bool]$j.IsBackup -or $jobType -in @('Backup', 'EpAgentBackup', 'EpAgentPolicy', 'VmbApiPolicyTempJob', 'NasBackup')
                    IsBackupCopy       = $jobType -match 'BackupSync|BackupCopy|SimpleBackupCopy'
                    IsReplica          = $jobType -match 'Replica'
                    IsAgent            = $jobType -match '^Ep'
                    IsVmJob            = $jobType -eq 'Backup' -and "$($j.BackupPlatform)" -in @('EVmware', 'EHyperV')
                    Enabled            = [bool]$j.IsScheduleEnabled
                    ObjectsCount       = $objCount
                    TargetRepoId       = "$(Get-Prop $tgtRepo @('Id'))"
                    TargetRepoName     = "$(Get-Prop $tgtRepo @('Name'))"
                    RetentionType      = $retType
                    RetentionValue     = $retValue
                    GFS                = ($gfs -join ' ')
                    GFSEnabled         = ($gfs.Count -gt 0)
                    Encrypted          = [bool](Get-Prop $st @('StorageEncryptionEnabled'))
                    HealthCheck        = [bool](Get-Prop $gen @('EnableRecheck'))
                    Compression        = Get-Prop $st @('CompressionLevel')
                    AppAware           = if ($vss) { [bool]$vss.Enabled } else { $null }
                    InlineScanJob      = [bool](Get-Prop (Get-Prop $o @('RansomwareOptions')) @('IsEnabledRansomwareInlineScanning'))
                    LinkedJobIds       = @(Invoke-Try { $j.LinkedJobIds } @() | ForEach-Object { "$_" })
                    LastRun            = Get-Prop $last @('CreationTime')
                    LastEnd            = Get-Prop $last @('EndTime')
                    LastResult         = "$(Get-Prop $last @('Result'))"
                    LastState          = "$(Get-Prop $last @('State'))"
                })
        }

        # Backup copy jobs: resolve sources and target (more reliable than LinkedJobIds)
        foreach ($bc in (ConvertTo-FlatArray (Invoke-Try { Get-VBRBackupCopyJob -WarningAction SilentlyContinue }))) {
            $existing = $list | Where-Object Id -eq "$($bc.Id)" | Select-Object -First 1
            $srcIds = @(ConvertTo-FlatArray (Get-Prop $bc @('BackupJob')) | ForEach-Object { "$($_.Id)" })
            if ($existing) {
                $existing.IsBackupCopy = $true
                if ($srcIds.Count) { $existing.LinkedJobIds = $srcIds }
                if (-not $existing.TargetRepoId) { $existing.TargetRepoId = "$(Get-Prop $bc.TargetRepository @('Id'))"; $existing.TargetRepoName = "$(Get-Prop $bc.TargetRepository @('Name'))" }
                $existing.Encrypted = $existing.Encrypted -or [bool](Get-Prop $bc.StorageOptions @('EncryptionEnabled'))
                $existing.GFSEnabled = $existing.GFSEnabled -or [bool]$bc.GFSRetentionEnabled
            }
            else {
                $list.Add([pscustomobject]@{
                        Id = "$($bc.Id)"; Name = "$($bc.Name)"; Description = "$($bc.Description)"; JobType = 'BackupCopy'; TypeText = "Backup Copy ($($bc.Mode))"; Platform = ''
                        IsBackup = $false; IsBackupCopy = $true; IsReplica = $false; IsAgent = $false; IsVmJob = $false; Enabled = [bool]$bc.JobEnabled; ObjectsCount = $null
                        TargetRepoId = "$(Get-Prop $bc.TargetRepository @('Id'))"; TargetRepoName = "$(Get-Prop $bc.TargetRepository @('Name'))"
                        RetentionType = "$($bc.RetentionType)"; RetentionValue = $bc.RetentionNumber; GFS = ''; GFSEnabled = [bool]$bc.GFSRetentionEnabled
                        Encrypted = [bool](Get-Prop $bc.StorageOptions @('EncryptionEnabled')); HealthCheck = [bool](Get-Prop $bc.HealthCheckOptions @('Enabled'))
                        Compression = $null; AppAware = $null; InlineScanJob = $false; LinkedJobIds = $srcIds
                        LastRun = $null; LastEnd = $null; LastResult = "$($bc.LastResult)"; LastState = "$($bc.LastState)"
                    })
            }
        }

        # Unstructured data (NAS / object) backup jobs, if not already returned
        foreach ($n in (ConvertTo-FlatArray (Invoke-Try { Get-VBRUnstructuredBackupJob }))) {
            if ($list | Where-Object Id -eq "$($n.Id)") { continue }
            $list.Add([pscustomobject]@{
                    Id = "$($n.Id)"; Name = "$($n.Name)"; Description = "$($n.Description)"; JobType = 'Unstructured'; TypeText = 'File/Object Backup'; Platform = 'Unstructured'
                    IsBackup = $true; IsBackupCopy = $false; IsReplica = $false; IsAgent = $false; IsVmJob = $false; Enabled = [bool](Get-Prop $n @('JobEnabled', 'Enabled'))
                    ObjectsCount = @(Get-Prop $n @('BackupObject')).Count
                    TargetRepoId = "$(Get-Prop (Get-Prop $n @('ShortTermBackupRepository', 'BackupRepository')) @('Id'))"
                    TargetRepoName = "$(Get-Prop (Get-Prop $n @('ShortTermBackupRepository', 'BackupRepository')) @('Name'))"
                    RetentionType = ''; RetentionValue = $null; GFS = ''; GFSEnabled = $false
                    Encrypted = [bool](Get-Prop (Get-Prop $n @('StorageOptions')) @('EncryptionEnabled')); HealthCheck = $null
                    Compression = $null; AppAware = $null; InlineScanJob = $false; LinkedJobIds = @()
                    LastRun = $null; LastEnd = $null; LastResult = "$(Get-Prop $n @('LastResult'))"; LastState = "$(Get-Prop $n @('LastState'))"
                })
        }
        $list.ToArray()
    }

    $v.SessionStats = Invoke-Collector "VBR: job sessions (last $SessionDays days)" {
        $since = (Get-Date).AddDays(-$SessionDays)
        $sessions = @(ConvertTo-FlatArray (Get-VBRBackupSession) | Where-Object { $_.CreationTime -ge $since })
        @($sessions | Group-Object { "$($_.JobId)" } | ForEach-Object {
                $g = @($_.Group)
                $ok = @($g | Where-Object { "$($_.Result)" -eq 'Success' }).Count
                $warn = @($g | Where-Object { "$($_.Result)" -eq 'Warning' }).Count
                $fail = @($g | Where-Object { "$($_.Result)" -eq 'Failed' }).Count
                $done = $ok + $warn + $fail
                [pscustomobject]@{
                    JobId = $_.Name; JobName = "$($g[0].JobName)"; JobType = "$($g[0].JobType)"
                    Sessions = $g.Count; Success = $ok; Warning = $warn; Failed = $fail
                    SuccessRate = if ($done) { [math]::Round(100 * ($ok + $warn) / $done, 1) } else { $null }
                    LastSession = ($g | Sort-Object CreationTime -Descending | Select-Object -First 1).CreationTime
                }
            } | Sort-Object JobName)
    }

    $v.SureBackupJobs = Invoke-Collector 'VBR: SureBackup jobs' {
        @(ConvertTo-FlatArray (Get-VBRSureBackupJob) | ForEach-Object {
                [pscustomobject]@{ Id = "$($_.Id)"; Name = "$($_.Name)"; Enabled = [bool](Get-Prop $_ @('IsEnabled', 'Enabled', 'JobEnabled')); LastResult = "$(Get-Prop $_ @('LastResult'))"; LastRun = Get-Prop $_ @('LastRun'); Mode = "$(Get-Prop $_ @('Mode','Type'))" }
            })
    }
    $v.SureBackupSessions = Invoke-Collector 'VBR: SureBackup sessions' {
        $since = (Get-Date).AddDays(-$SessionDays)
        @(ConvertTo-FlatArray (Get-VBRSureBackupSession) | Where-Object { (Get-Prop $_ @('CreationTime')) -ge $since } | ForEach-Object {
                [pscustomobject]@{ JobId = "$(Get-Prop $_ @('JobId'))"; Name = "$(Get-Prop $_ @('Name','JobName'))"; CreationTime = Get-Prop $_ @('CreationTime'); Result = "$(Get-Prop $_ @('Result'))" }
            })
    }

    $v.Tape = Invoke-Collector 'VBR: tape' {
        $libs = @(ConvertTo-FlatArray (Invoke-Try { Get-VBRTapeLibrary }))
        $pools = @(ConvertTo-FlatArray (Invoke-Try { Get-VBRTapeMediaPool }))
        $tj = @(ConvertTo-FlatArray (Invoke-Try { Get-VBRTapeJob }))
        [pscustomobject]@{
            Libraries  = @($libs | ForEach-Object { "$($_.Name)" })
            MediaPools = @($pools | ForEach-Object { [pscustomobject]@{ Name = "$($_.Name)"; Type = "$($_.Type)"; Worm = [bool](Get-Prop $_ @('Worm', 'IsWorm')); Encrypted = [bool](Get-Prop (Get-Prop $_ @('EncryptionOptions')) @('Enabled')) } })
            Jobs       = @($tj | ForEach-Object {
                    [pscustomobject]@{
                        Id = "$($_.Id)"; Name = "$($_.Name)"; Type = "$($_.Type)"; Enabled = [bool](Get-Prop $_ @('Enabled'))
                        LastResult = "$($_.LastResult)"; SourceJobIds = @(ConvertTo-FlatArray (Get-Prop $_ @('Object')) | ForEach-Object { "$(Get-Prop $_ @('Id'))" })
                    }
                })
        }
    }

    $v.ProtectionGroups = Invoke-Collector 'VBR: protection groups' {
        @(ConvertTo-FlatArray (Get-VBRProtectionGroup) | ForEach-Object { [pscustomobject]@{ Name = "$($_.Name)"; Type = "$($_.Type)"; Enabled = [bool]$_.Enabled; Container = "$($_.Container)" } })
    }
    $v.CdpPolicies = Invoke-Collector 'VBR: CDP policies' {
        @(ConvertTo-FlatArray (Get-VBRCDPPolicy) | ForEach-Object { [pscustomobject]@{ Name = "$($_.Name)"; Enabled = [bool](Get-Prop $_ @('IsEnabled', 'Enabled')) } })
    }

    return [pscustomobject]$v
}



