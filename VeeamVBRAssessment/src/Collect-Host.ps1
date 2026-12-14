# Collects hardening-relevant data from the local Windows host (the VBR server). Read-only.

function Get-RegValue {
    param([string]$Path, [string]$Name)
    try { (Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction Stop).$Name } catch { $null }
}

function Get-HostData {
    $h = [ordered]@{}

    $h.System = Invoke-Collector 'Host: OS & hardware' {
        $os = Get-CimInstance Win32_OperatingSystem
        $cs = Get-CimInstance Win32_ComputerSystem
        $cpu = @(Get-CimInstance Win32_Processor)
        [pscustomobject]@{
            ComputerName     = $env:COMPUTERNAME
            SystemDrive      = $env:SystemDrive
            FQDN             = [System.Net.Dns]::GetHostEntry('localhost').HostName
            OSCaption        = $os.Caption
            OSVersion        = $os.Version
            OSBuild          = [int]$os.BuildNumber
            UBR              = Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'UBR'
            DisplayVersion   = Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' 'DisplayVersion'
            InstallDate      = $os.InstallDate
            LastBoot         = $os.LastBootUpTime
            UptimeDays       = [math]::Round(((Get-Date) - $os.LastBootUpTime).TotalDays, 1)
            PartOfDomain     = [bool]$cs.PartOfDomain
            Domain           = $cs.Domain
            DomainRole       = [int]$cs.DomainRole
            Manufacturer     = $cs.Manufacturer
            Model            = $cs.Model
            IsVirtual        = ($cs.Model -match 'Virtual|VMware|KVM|HVM|Xen|QEMU|Proxmox') -or ($cs.Manufacturer -match 'VMware|QEMU|Xen|Microsoft Corporation|innotek|Nutanix|Red Hat')
            CPUSockets       = $cpu.Count
            CPUCores         = ($cpu | Measure-Object NumberOfCores -Sum).Sum
            LogicalCPUs      = [int]$cs.NumberOfLogicalProcessors
            CPUName          = ($cpu | Select-Object -First 1).Name
            RAMGB            = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
            TimeZone         = (Get-TimeZone).Id
            PSVersion        = $PSVersionTable.PSVersion.ToString()
        }
    }

    $h.Volumes = Invoke-Collector 'Host: volumes' {
        @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object {
                [pscustomobject]@{
                    Drive      = $_.DeviceID
                    Label      = $_.VolumeName
                    FileSystem = $_.FileSystem
                    SizeGB     = ConvertTo-GB $_.Size
                    FreeGB     = ConvertTo-GB $_.FreeSpace
                    FreePct    = if ($_.Size) { [math]::Round(100 * $_.FreeSpace / $_.Size, 1) } else { $null }
                }
            })
    }

    $h.Hotfixes = Invoke-Collector 'Host: hotfixes' {
        $hf = @(Get-CimInstance Win32_QuickFixEngineering | ForEach-Object {
                $d = $null
                try { if ($_.InstalledOn) { $d = [datetime]$_.InstalledOn } } catch { }
                [pscustomobject]@{ HotFixID = $_.HotFixID; Description = $_.Description; InstalledOn = $d }
            })
        $last = $hf | Where-Object InstalledOn | Sort-Object InstalledOn -Descending | Select-Object -First 1
        # Windows Update agent registry (more reliable than QFE on recent builds)
        $wuLast = Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\Results\Install' 'LastSuccessTime'
        [pscustomobject]@{
            Count            = $hf.Count
            LastInstalled    = if ($last) { $last.InstalledOn } else { $null }
            LastHotFixId     = if ($last) { $last.HotFixID } else { $null }
            WULastSuccess    = $wuLast
            Recent           = @($hf | Where-Object InstalledOn | Sort-Object InstalledOn -Descending | Select-Object -First 10)
        }
    }

    $h.PendingReboot = Invoke-Collector 'Host: pending reboot' {
        $r = @()
        if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') { $r += 'CBS' }
        if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { $r += 'WindowsUpdate' }
        if (Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' 'PendingFileRenameOperations') { $r += 'PendingFileRename' }
        [pscustomobject]@{ Pending = ($r.Count -gt 0); Reasons = $r }
    }

    $h.Defender = Invoke-Collector 'Host: Defender' {
        $mp = Get-MpComputerStatus -ErrorAction Stop
        [pscustomobject]@{
            Available                 = $true
            AMServiceEnabled          = $mp.AMServiceEnabled
            AntivirusEnabled          = $mp.AntivirusEnabled
            RealTimeProtectionEnabled = $mp.RealTimeProtectionEnabled
            IsTamperProtected         = $mp.IsTamperProtected
            AMRunningMode             = "$($mp.AMRunningMode)"
            SignatureAgeDays          = $mp.AntivirusSignatureAge
            SignatureLastUpdated      = $mp.AntivirusSignatureLastUpdated
        }
    }
    if (-not $h.Defender) { $h.Defender = [pscustomobject]@{ Available = $false } }

    $h.AntivirusProducts = Invoke-Collector 'Host: third-party AV services' {
        # Server SKUs have no SecurityCenter2; detect common AV/EDR agents by service name.
        $pattern = 'Sophos|McAfee|Trellix|Symantec|SepMaster|ccSvcHst|CrowdStrike|CSFalcon|SentinelAgent|SentinelOne|Cylance|ESET|ekrn|Kaspersky|klnagent|avp|TrendMicro|ds_agent|Bitdefender|EPSecurity|CarbonBlack|CbDefense|cortex|Traps|cyserver|WithSecure|FSecure|Panda|Webroot|Malwarebytes|Harfanglab|Elastic Agent|Wazuh|Cybereason|Tanium|Fortinet|FortiEDR|FortiClient'
        @(Get-CimInstance Win32_Service | Where-Object { $_.Name -match $pattern -or $_.DisplayName -match $pattern } |
                Select-Object Name, DisplayName, State, StartMode)
    }

    $h.Firewall = Invoke-Collector 'Host: firewall' {
        @(Get-NetFirewallProfile -PolicyStore ActiveStore | ForEach-Object {
                [pscustomobject]@{ Profile = "$($_.Name)"; Enabled = ("$($_.Enabled)" -eq 'True'); DefaultInbound = "$($_.DefaultInboundAction)" }
            })
    }

    $h.RDP = Invoke-Collector 'Host: RDP' {
        $deny = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' 'fDenyTSConnections'
        $nla = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' 'UserAuthentication'
        $port = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' 'PortNumber'
        $svc = Get-Service TermService -ErrorAction SilentlyContinue
        [pscustomobject]@{
            Enabled      = ($deny -eq 0)
            NLARequired  = ($nla -eq 1)
            Port         = $port
            ServiceState = "$($svc.Status)"
            ServiceStart = "$($svc.StartType)"
        }
    }

    $h.Smb = Invoke-Collector 'Host: SMB' {
        $cfg = Get-SmbServerConfiguration -ErrorAction Stop
        $client = Get-SmbClientConfiguration -ErrorAction SilentlyContinue
        $smb1Feature = $null
        try { $smb1Feature = (Get-CimInstance -ClassName Win32_OptionalFeature -Filter "Name='SMB1Protocol'").InstallState } catch { }
        [pscustomobject]@{
            SMB1ServerEnabled        = [bool]$cfg.EnableSMB1Protocol
            SMB1FeatureInstallState  = $smb1Feature   # 1 = enabled, 2 = disabled
            ServerSigningRequired    = [bool]$cfg.RequireSecuritySignature
            ServerEncryptData        = [bool]$cfg.EncryptData
            ClientSigningRequired    = if ($client) { [bool]$client.RequireSecuritySignature } else { $null }
        }
    }

    $h.Tls = Invoke-Collector 'Host: SCHANNEL protocols' {
        $base = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL\Protocols'
        @('SSL 2.0', 'SSL 3.0', 'TLS 1.0', 'TLS 1.1', 'TLS 1.2', 'TLS 1.3') | ForEach-Object {
            $srv = "$base\$_\Server"
            $en = Get-RegValue $srv 'Enabled'
            $dbd = Get-RegValue $srv 'DisabledByDefault'
            # Missing key => OS default. On Windows Server 2016-2022 TLS 1.0/1.1 are enabled by default; SSL 2/3 disabled.
            # TLS 1.3 is enabled by default from Windows Server 2022 (build 20348).
            $defaults = @('TLS 1.0', 'TLS 1.1', 'TLS 1.2') + $(if ([Environment]::OSVersion.Version.Build -ge 20348) { 'TLS 1.3' } else { @() })
            $effective = if ($null -ne $en) { $en -ne 0 } else { $_ -in $defaults }
            [pscustomobject]@{ Protocol = $_; EnabledValue = $en; DisabledByDefault = $dbd; EffectiveEnabled = $effective }
        }
    }

    $h.Lsa = Invoke-Collector 'Host: LSA / credential protection' {
        $runAsPpl = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' 'RunAsPPL'
        $wdigest = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\SecurityProviders\WDigest' 'UseLogonCredential'
        $lmLevel = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' 'LmCompatibilityLevel'
        $cgRunning = $null; $cgConfigured = $null
        try {
            $dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction Stop
            $cgRunning = @($dg.SecurityServicesRunning) -contains 1
            $cgConfigured = @($dg.SecurityServicesConfigured) -contains 1
        }
        catch { }
        [pscustomobject]@{
            RunAsPPL                = $runAsPpl
            LsaProtected            = ($runAsPpl -in 1, 2)
            WDigestUseLogonCred     = $wdigest
            WDigestSafe             = ($wdigest -ne 1)
            LmCompatibilityLevel    = $lmLevel
            CredentialGuardRunning  = $cgRunning
            CredentialGuardConfigured = $cgConfigured
        }
    }

    $h.NameResolution = Invoke-Collector 'Host: LLMNR / NetBIOS / WPAD' {
        $llmnr = Get-RegValue 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient' 'EnableMulticast'
        $nb = @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled=True' | ForEach-Object {
                [pscustomobject]@{ Adapter = $_.Description; TcpipNetbiosOptions = $_.TcpipNetbiosOptions; IP = ($_.IPAddress -join ' ') }
            })
        $wpadSvc = Get-Service WinHttpAutoProxySvc -ErrorAction SilentlyContinue
        $wpadDisabledReg = Get-RegValue 'HKLM:\SYSTEM\CurrentControlSet\Services\WinHttpAutoProxySvc' 'Start'
        [pscustomobject]@{
            LLMNRDisabled      = ($llmnr -eq 0)
            NetBiosAdapters    = $nb
            NetBiosDisabledAll = (@($nb | Where-Object { $_.TcpipNetbiosOptions -ne 2 }).Count -eq 0)
            WpadServiceStart   = "$($wpadSvc.StartType)"
            WpadDisabled       = ($wpadDisabledReg -eq 4)
        }
    }

    $h.Services = Invoke-Collector 'Host: services' {
        $names = 'RemoteRegistry', 'WinRM', 'Spooler', 'TermService', 'WinHttpAutoProxySvc', 'SNMP', 'TlntSvr', 'FTPSVC', 'W3SVC', 'sshd'
        @(Get-CimInstance Win32_Service | Where-Object { $_.Name -in $names } | ForEach-Object {
                [pscustomobject]@{ Name = $_.Name; DisplayName = $_.DisplayName; State = $_.State; StartMode = $_.StartMode; StartName = $_.StartName }
            })
    }

    $h.VeeamServices = Invoke-Collector 'Host: Veeam services' {
        @(Get-CimInstance Win32_Service | Where-Object { $_.Name -like 'Veeam*' -or $_.DisplayName -like 'Veeam*' -or $_.Name -like 'postgresql*' -or $_.Name -like 'MSSQL*' } | ForEach-Object {
                [pscustomobject]@{ Name = $_.Name; DisplayName = $_.DisplayName; State = $_.State; StartMode = $_.StartMode; StartName = $_.StartName; PathName = $_.PathName }
            } | Sort-Object Name)
    }

    $h.ScriptHost = Invoke-Collector 'Host: Windows Script Host' {
        $v = Get-RegValue 'HKLM:\SOFTWARE\Microsoft\Windows Script Host\Settings' 'Enabled'
        [pscustomobject]@{ EnabledValue = $v; Disabled = ($v -eq 0) }
    }

    $h.LocalAdmins = Invoke-Collector 'Host: local Administrators' {
        # Use ADSI: Get-LocalGroupMember fails on orphaned SIDs
        $grp = [ADSI]"WinNT://./Administrators,group"
        @($grp.psbase.Invoke('Members') | ForEach-Object {
                $path = $_.GetType().InvokeMember('ADsPath', 'GetProperty', $null, $_, $null)
                $class = $_.GetType().InvokeMember('Class', 'GetProperty', $null, $_, $null)
                [pscustomobject]@{ Member = ($path -replace '^WinNT://', '' -replace '/', '\'); Class = $class }
            })
    }

    $h.LocalUsers = Invoke-Collector 'Host: local users' {
        @(Get-LocalUser | ForEach-Object {
                [pscustomobject]@{ Name = $_.Name; Enabled = $_.Enabled; PasswordLastSet = $_.PasswordLastSet; LastLogon = $_.LastLogon; SID = "$($_.SID)" }
            })
    }

    $h.Features = Invoke-Collector 'Host: server roles' {
        @(Get-CimInstance Win32_ServerFeature -ErrorAction Stop | Select-Object ID, Name)
    }

    $h.SecureBoot = Invoke-Collector 'Host: Secure Boot' {
        try { [pscustomobject]@{ Enabled = [bool](Confirm-SecureBootUEFI -ErrorAction Stop); Supported = $true } }
        catch { [pscustomobject]@{ Enabled = $false; Supported = $false; Note = $_.Exception.Message } }
    }

    $h.BitLocker = Invoke-Collector 'Host: BitLocker' {
        # The CIM namespace exists only when the BitLocker feature is installed
        $ns = Get-CimInstance -Namespace root\cimv2\security -ClassName __NAMESPACE -Filter "Name='MicrosoftVolumeEncryption'" -ErrorAction SilentlyContinue
        if (-not $ns) { return [pscustomobject]@{ FeatureInstalled = $false; Volumes = @() } }
        [pscustomobject]@{
            FeatureInstalled = $true
            Volumes          = @(Get-CimInstance -Namespace root\cimv2\security\microsoftvolumeencryption -ClassName Win32_EncryptableVolume -ErrorAction Stop | ForEach-Object {
                    [pscustomobject]@{ Drive = $_.DriveLetter; ProtectionStatus = $_.ProtectionStatus }   # 1 = protected
                })
        }
    }

    $h.PowerShellV2 = Invoke-Collector 'Host: PowerShell v2 engine' {
        $f = Get-CimInstance -ClassName Win32_OptionalFeature -Filter "Name='MicrosoftWindowsPowerShellV2Root' OR Name='MicrosoftWindowsPowerShellV2'" -ErrorAction Stop
        [pscustomobject]@{ Installed = (@($f | Where-Object InstallState -eq 1).Count -gt 0) }
    }

    $h.ListeningPorts = Invoke-Collector 'Host: listening TCP ports' {
        $procs = @{}; Get-Process | ForEach-Object { $procs[$_.Id] = $_.ProcessName }
        @(Get-NetTCPConnection -State Listen -ErrorAction Stop |
                Where-Object { $_.LocalAddress -notin '127.0.0.1', '::1' } |
                Sort-Object LocalPort -Unique |
                ForEach-Object { [pscustomobject]@{ Port = $_.LocalPort; Address = $_.LocalAddress; Process = $procs[[int]$_.OwningProcess] } })
    }

    $h.AuditPolicy = Invoke-Collector 'Host: event log sizes' {
        @('Security', 'System', 'Application', 'Veeam Backup') | ForEach-Object {
            try {
                $l = Get-WinEvent -ListLog $_ -ErrorAction Stop
                [pscustomobject]@{ Log = $_; MaxSizeMB = [math]::Round($l.MaximumSizeInBytes / 1MB); Mode = "$($l.LogMode)"; Records = $l.RecordCount }
            }
            catch { }
        }
    }

    return [pscustomobject]$h
}



