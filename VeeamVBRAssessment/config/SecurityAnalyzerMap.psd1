@{
    # Veeam Security & Compliance Analyzer check types (Get-VBRSecurityComplianceAnalyzerResults .Type).
    # Code:      short, stable finding ID used in the reports.
    # CoveredBy: the assessment rule that checks the same thing with its own evidence. If that rule produced a finding,
    #            the analyzer result is shown only in the analyzer table and is not scored twice.
    # Otherwise a finding with the Code is generated with the Category/Severity below.
    # Unknown types (new builds) fall back to ID 'SCA-<Type>', category SCA, severity Medium, auto-generated title.

    RemoteDesktopServiceDisabled            = @{ Code = 'SCA-01'; CoveredBy = 'HST-006'; Category = 'HOST'; Severity = 'Medium'
        en = @{ T = 'Remote Desktop Services disabled'; R = 'Disable the Remote Desktop service on the backup server.' }
        it = @{ T = 'Servizi Desktop remoto disabilitati'; R = 'Disabilitare il servizio Desktop remoto sul backup server.' } }
    RemoteRegistryDisabled                  = @{ Code = 'SCA-02'; CoveredBy = 'HST-015'; Category = 'HOST'; Severity = 'Medium'
        en = @{ T = 'Remote Registry service disabled'; R = 'Disable the Remote Registry service.' }
        it = @{ T = 'Servizio Registro remoto disabilitato'; R = 'Disabilitare il servizio Registro remoto.' } }
    WinRmServiceDisabled                    = @{ Code = 'SCA-03'; CoveredBy = 'HST-016'; Category = 'HOST'; Severity = 'Medium'
        en = @{ T = 'Windows Remote Management (WinRM) service disabled'; R = 'Disable the WinRM service.' }
        it = @{ T = 'Servizio Windows Remote Management (WinRM) disabilitato'; R = 'Disabilitare il servizio WinRM.' } }
    FirewallEnabled                         = @{ Code = 'SCA-04'; CoveredBy = 'HST-005'; Category = 'HOST'; Severity = 'High'
        en = @{ T = 'Windows Firewall enabled'; R = 'Enable Windows Firewall on all profiles.' }
        it = @{ T = 'Windows Firewall abilitato'; R = 'Abilitare Windows Firewall su tutti i profili.' } }
    MfaEnabledInBackupConsole               = @{ Code = 'SCA-05'; Category = 'ACCESS'; Severity = 'High'
        en = @{ T = 'Multi-factor authentication (MFA) for the backup console'; R = 'Enable MFA for all users of the Veeam console (Users and Roles > Require MFA). Use a dedicated service account excluded from MFA only for automation.' }
        it = @{ T = 'Autenticazione a più fattori (MFA) per la console di backup'; R = 'Abilitare la MFA per tutti gli utenti della console Veeam (Users and Roles > Require MFA). Escludere dalla MFA solo un account di servizio dedicato all''automazione.' } }
    ImmutableOrOfflineMediaPresence         = @{ Code = 'SCA-06'; CoveredBy = 'RES-001'; Category = 'RESILIENCE'; Severity = 'Critical'
        en = @{ T = 'Immutable or offline (air-gapped) media present'; R = 'Use at least one immutable or offline repository.' }
        it = @{ T = 'Presenza di supporti immutabili o offline (air-gapped)'; R = 'Usare almeno un repository immutabile o offline.' } }
    LossProtectionEnabled                   = @{ Code = 'SCA-07'; Category = 'ENCRYPT'; Severity = 'Medium'
        en = @{ T = 'Encryption password loss protection enabled'; R = 'Enable password loss protection in Veeam Backup Enterprise Manager, or use a KMS, so encrypted backups can be recovered if a password is lost.' }
        it = @{ T = 'Loss protection delle password di cifratura abilitata'; R = 'Abilitare la password loss protection in Veeam Backup Enterprise Manager, o usare un KMS, per poter recuperare i backup cifrati in caso di perdita della password.' } }
    EmailNotificationsEnabled               = @{ Code = 'SCA-08'; CoveredBy = 'MON-001'; Category = 'MONITOR'; Severity = 'Medium'
        en = @{ T = 'E-mail notifications enabled'; R = 'Configure global e-mail notifications.' }
        it = @{ T = 'Notifiche e-mail abilitate'; R = 'Configurare le notifiche e-mail globali.' } }
    ConfigurationBackupEnabledAndEncrypted  = @{ Code = 'SCA-09'; CoveredBy = 'CFG-002'; Category = 'CONFIG'; Severity = 'High'
        en = @{ T = 'Configuration backup enabled and encrypted'; R = 'Enable an encrypted configuration backup.' }
        it = @{ T = 'Configuration backup abilitato e cifrato'; R = 'Abilitare un configuration backup cifrato.' } }
    BackupServerInProductionDomain          = @{ Code = 'SCA-10'; CoveredBy = 'HST-001'; Category = 'HOST'; Severity = 'High'
        en = @{ T = 'Backup server is not a member of the production domain'; R = 'Use a workgroup or a dedicated management domain.' }
        it = @{ T = 'Il backup server non è membro del dominio di produzione'; R = 'Usare un workgroup o un dominio di management dedicato.' } }
    ContainBackupCopies                     = @{ Code = 'SCA-11'; CoveredBy = 'RES-004'; Category = 'RESILIENCE'; Severity = 'High'
        en = @{ T = 'Backups have secondary copies (3-2-1)'; R = 'Create backup copies of all backups.' }
        it = @{ T = 'I backup hanno copie secondarie (3-2-1)'; R = 'Creare copie secondarie di tutti i backup.' } }
    ReverseIncrementalInUse                 = @{ Code = 'SCA-12'; Category = 'JOBS'; Severity = 'Low'
        en = @{ T = 'Reverse incremental backup mode not in use'; R = 'Switch jobs from reverse incremental to forward incremental with periodic synthetic or active fulls (better performance, required for some immutability scenarios).' }
        it = @{ T = 'Modalità reverse incremental non utilizzata'; R = 'Convertire i job da reverse incremental a forward incremental con synthetic o active full periodici (prestazioni migliori, richiesto da alcuni scenari di immutabilità).' } }
    JobsTargetingCloudRepositoriesEncrypted = @{ Code = 'SCA-13'; Category = 'ENCRYPT'; Severity = 'High'
        en = @{ T = 'Jobs targeting cloud repositories are encrypted'; R = 'Enable encryption on all jobs whose target is a cloud or object storage repository.' }
        it = @{ T = 'I job verso repository cloud sono cifrati'; R = 'Abilitare la cifratura su tutti i job la cui destinazione è un repository cloud o object storage.' } }
    ManualLinuxHostAuthentication           = @{ Code = 'SCA-14'; CoveredBy = 'ACC-005'; Category = 'ACCESS'; Severity = 'Medium'
        en = @{ T = 'Manual Linux host fingerprint verification'; R = 'Disable automatic trust of Linux host fingerprints.' }
        it = @{ T = 'Verifica manuale delle fingerprint degli host Linux'; R = 'Disabilitare la fiducia automatica nelle fingerprint degli host Linux.' } }
    ConfigurationBackupRepositoryNotLocal   = @{ Code = 'SCA-15'; CoveredBy = 'CFG-003'; Category = 'CONFIG'; Severity = 'High'
        en = @{ T = 'Configuration backup not stored on the backup server'; R = 'Store configuration backups on a remote repository.' }
        it = @{ T = 'Configuration backup non salvato sul backup server'; R = 'Salvare il configuration backup su un repository remoto.' } }
    ViProxyTrafficEncrypted                 = @{ Code = 'SCA-16'; CoveredBy = 'INF-002'; Category = 'INFRA'; Severity = 'Low'
        en = @{ T = 'Host-to-proxy traffic encrypted (NBDSSL)'; R = 'Enable encryption of data in network mode on VMware proxies.' }
        it = @{ T = 'Traffico host-proxy cifrato (NBDSSL)'; R = 'Abilitare la cifratura dei dati in network mode sui proxy VMware.' } }
    CSmbSigningAndEncryptionEnabled         = @{ Code = 'SCA-17'; CoveredBy = 'HST-008'; Category = 'HOST'; Severity = 'Medium'
        en = @{ T = 'SMB signing and encryption enabled'; R = 'Enable SMB signing and encryption.' }
        it = @{ T = 'Firma e cifratura SMB abilitate'; R = 'Abilitare firma e cifratura SMB.' } }
    WDigestNotStorePasswordsInMemory        = @{ Code = 'SCA-18'; CoveredBy = 'HST-012'; Category = 'HOST'; Severity = 'High'
        en = @{ T = 'WDigest does not store credentials in memory'; R = 'Set WDigest UseLogonCredential to 0.' }
        it = @{ T = 'WDigest non memorizza credenziali in memoria'; R = 'Impostare WDigest UseLogonCredential a 0.' } }
    WebProxyAutoDiscoveryDisabled           = @{ Code = 'SCA-19'; CoveredBy = 'HST-018'; Category = 'HOST'; Severity = 'Low'
        en = @{ T = 'Web Proxy Auto-Discovery disabled'; R = 'Disable the WinHTTP Web Proxy Auto-Discovery service.' }
        it = @{ T = 'Web Proxy Auto-Discovery disabilitato'; R = 'Disabilitare il servizio WinHTTP Web Proxy Auto-Discovery.' } }
    HardenedRepositoryNotVirtual            = @{ Code = 'SCA-20'; Category = 'RESILIENCE'; Severity = 'Medium'
        en = @{ T = 'Hardened repositories are not virtual machines'; R = 'Run hardened repositories on physical servers: a VM can be deleted or its disks accessed through the hypervisor, bypassing immutability.' }
        it = @{ T = 'Gli hardened repository non sono macchine virtuali'; R = 'Eseguire gli hardened repository su server fisici: una VM può essere cancellata o i suoi dischi letti tramite l''hypervisor, aggirando l''immutabilità.' } }
    OutdatedSslAndTlsDisabled               = @{ Code = 'SCA-21'; CoveredBy = 'HST-009'; Category = 'HOST'; Severity = 'Medium'
        en = @{ T = 'Outdated SSL and TLS versions disabled'; R = 'Disable SSL 2.0/3.0 and TLS 1.0/1.1.' }
        it = @{ T = 'Versioni SSL e TLS obsolete disabilitate'; R = 'Disabilitare SSL 2.0/3.0 e TLS 1.0/1.1.' } }
    TrafficEncryptionEnabled                = @{ Code = 'SCA-22'; CoveredBy = 'ENC-003'; Category = 'ENCRYPT'; Severity = 'Low'
        en = @{ T = 'Network traffic encryption enabled'; R = 'Enable network traffic encryption rules.' }
        it = @{ T = 'Cifratura del traffico di rete abilitata'; R = 'Abilitare le regole di cifratura del traffico di rete.' } }
    LinuxServersUsingSSHKeys                = @{ Code = 'SCA-23'; Category = 'ACCESS'; Severity = 'Medium'
        en = @{ T = 'Linux servers use SSH key authentication'; R = 'Use SSH key-based authentication (or single-use credentials for hardened repositories) instead of passwords for Linux servers.' }
        it = @{ T = 'I server Linux usano l''autenticazione con chiave SSH'; R = 'Usare l''autenticazione con chiave SSH (o credenziali monouso per gli hardened repository) al posto delle password per i server Linux.' } }
    WindowsScriptHostDisabled               = @{ Code = 'SCA-24'; CoveredBy = 'HST-017'; Category = 'HOST'; Severity = 'Low'
        en = @{ T = 'Windows Script Host disabled'; R = 'Disable Windows Script Host.' }
        it = @{ T = 'Windows Script Host disabilitato'; R = 'Disabilitare Windows Script Host.' } }
    SMB1ProtocolDisabled                    = @{ Code = 'SCA-25'; CoveredBy = 'HST-007'; Category = 'HOST'; Severity = 'High'
        en = @{ T = 'SMBv1 protocol disabled'; R = 'Disable SMBv1.' }
        it = @{ T = 'Protocollo SMBv1 disabilitato'; R = 'Disabilitare SMBv1.' } }
    LLMNRDisabled                           = @{ Code = 'SCA-26'; CoveredBy = 'HST-013'; Category = 'HOST'; Severity = 'Medium'
        en = @{ T = 'Link-Local Multicast Name Resolution (LLMNR) disabled'; R = 'Disable LLMNR.' }
        it = @{ T = 'Link-Local Multicast Name Resolution (LLMNR) disabilitato'; R = 'Disabilitare LLMNR.' } }
    BackupServicesUnderLocalSystem          = @{ Code = 'SCA-27'; CoveredBy = 'HST-020'; Category = 'HOST'; Severity = 'Medium'
        en = @{ T = 'Backup services run under the LocalSystem account'; R = 'Run Veeam services as LocalSystem.' }
        it = @{ T = 'I servizi di backup girano con l''account LocalSystem'; R = 'Eseguire i servizi Veeam come LocalSystem.' } }
    PasswordsRotation                       = @{ Code = 'SCA-28'; CoveredBy = 'ACC-003'; Category = 'ACCESS'; Severity = 'Medium'
        en = @{ T = 'Stored credentials are rotated'; R = 'Rotate stored credentials at least yearly.' }
        it = @{ T = 'Le credenziali memorizzate vengono ruotate'; R = 'Ruotare le credenziali memorizzate almeno annualmente.' } }
    HardenedRepositorySshDisabled           = @{ Code = 'SCA-29'; Category = 'RESILIENCE'; Severity = 'High'
        en = @{ T = 'SSH disabled on hardened repositories'; R = 'Disable the SSH service on hardened repositories after deployment; use single-use credentials.' }
        it = @{ T = 'SSH disabilitato sugli hardened repository'; R = 'Disabilitare il servizio SSH sugli hardened repository dopo il deployment; usare credenziali monouso.' } }
    OsBucketsInComplianceMode               = @{ Code = 'SCA-30'; Category = 'RESILIENCE'; Severity = 'Medium'
        en = @{ T = 'Object storage buckets use object lock in compliance mode'; R = 'Use compliance mode (not governance mode) for object lock on S3 buckets, so retention cannot be shortened by privileged users.' }
        it = @{ T = 'I bucket di object storage usano object lock in compliance mode'; R = 'Usare la compliance mode (non la governance mode) per l''object lock dei bucket S3, così che la retention non possa essere ridotta da utenti privilegiati.' } }
    BackupServerUpToDate                    = @{ Code = 'SCA-31'; Category = 'PLATFORM'; Severity = 'High'
        en = @{ T = 'Backup server is up to date'; R = 'Install the latest Veeam Backup & Replication updates and patches.' }
        it = @{ T = 'Il backup server è aggiornato'; R = 'Installare gli ultimi aggiornamenti e patch di Veeam Backup & Replication.' } }
    PostgreSqlUseRecommendedSettings        = @{ Code = 'SCA-32'; Category = 'PLATFORM'; Severity = 'Low'
        en = @{ T = 'PostgreSQL uses the recommended settings'; R = 'Apply the Veeam-recommended PostgreSQL settings (Set-VBRPSQLDatabaseServerLimits) and restart the PostgreSQL service.' }
        it = @{ T = 'PostgreSQL usa le impostazioni consigliate'; R = 'Applicare le impostazioni PostgreSQL consigliate da Veeam (Set-VBRPSQLDatabaseServerLimits) e riavviare il servizio PostgreSQL.' } }
    HardenedRepositoryNotContainsNBDProxies = @{ Code = 'SCA-33'; Category = 'RESILIENCE'; Severity = 'Medium'
        en = @{ T = 'Hardened repositories are not used as backup proxies'; R = 'Do not assign the VMware backup proxy role to hardened repository servers: it requires credentials to vCenter on the immutable host.' }
        it = @{ T = 'Gli hardened repository non sono usati come proxy di backup'; R = 'Non assegnare il ruolo di proxy VMware ai server hardened repository: richiede credenziali vCenter sull''host immutabile.' } }
    EncryptionPasswordsComplexityRules      = @{ Code = 'SCA-34'; Category = 'ENCRYPT'; Severity = 'Medium'
        en = @{ T = 'Encryption passwords meet complexity rules'; R = 'Use encryption passwords of at least 12 characters with upper/lower case, digits and symbols.' }
        it = @{ T = 'Le password di cifratura rispettano i requisiti di complessità'; R = 'Usare password di cifratura di almeno 12 caratteri con maiuscole, minuscole, numeri e simboli.' } }
    CredentialsPasswordsComplexityRules     = @{ Code = 'SCA-35'; Category = 'ACCESS'; Severity = 'Medium'
        en = @{ T = 'Stored credentials passwords meet complexity rules'; R = 'Use passwords of at least 12 characters with upper/lower case, digits and symbols for all stored credentials.' }
        it = @{ T = 'Le password delle credenziali memorizzate rispettano i requisiti di complessità'; R = 'Usare password di almeno 12 caratteri con maiuscole, minuscole, numeri e simboli per tutte le credenziali memorizzate.' } }
    CredentialsGuardConfigured              = @{ Code = 'SCA-36'; CoveredBy = 'HST-011'; Category = 'HOST'; Severity = 'Low'
        en = @{ T = 'Credential Guard configured'; R = 'Enable Credential Guard.' }
        it = @{ T = 'Credential Guard configurato'; R = 'Abilitare Credential Guard.' } }
    LsassProtectedProcess                   = @{ Code = 'SCA-37'; CoveredBy = 'HST-010'; Category = 'HOST'; Severity = 'Medium'
        en = @{ T = 'LSASS runs as a protected process'; R = 'Enable LSA protection (RunAsPPL).' }
        it = @{ T = 'LSASS è eseguito come processo protetto'; R = 'Abilitare la protezione LSA (RunAsPPL).' } }
    NetBiosDisabled                         = @{ Code = 'SCA-38'; CoveredBy = 'HST-014'; Category = 'HOST'; Severity = 'Low'
        en = @{ T = 'NetBIOS over TCP/IP disabled'; R = 'Disable NetBIOS over TCP/IP on all adapters.' }
        it = @{ T = 'NetBIOS su TCP/IP disabilitato'; R = 'Disabilitare NetBIOS su TCP/IP su tutte le schede di rete.' } }
}
