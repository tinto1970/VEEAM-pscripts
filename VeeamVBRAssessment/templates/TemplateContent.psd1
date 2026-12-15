#
# Content of the Word assessment template (Italian + English).
# Structure follows the Veeam Best Practice guides:
#   https://bp.veeam.com/vbr       (Assess / Design / Build / Operate)
#   https://bp.veeam.com/security  (System Resilience / Least Privilege / Assume Breach / Proactive Validation)
#
# Inline markup inside any text:
#   **bold**          bold run
#   [[placeholder]]   yellow highlighted placeholder, rendered as [placeholder]
# Table cell tokens:
#   {rating}          drop-down content control Good / Attention / Risk / N/A
#   {priority}        drop-down content control High / Medium / Low
# Lines starting with '- ' inside BP / Found arrays are rendered as bullets.
# Write apostrophes as '' (escaped ASCII quote); the generator renders them as typographic apostrophes.
#
@{
    Strings = @{
        it = @{
            DocTitle      = 'Veeam Backup & Replication'
            DocSubtitle   = 'Health Check & Security Assessment'
            CoverCustomer = 'Cliente'
            CoverScope    = 'Ambiente'
            CoverDate     = 'Data'
            CoverVersion  = 'Versione documento'
            CoverAuthor   = 'Redatto da'
            CoverClass    = 'Classificazione'
            Confidential  = 'Riservato – uso interno del cliente'
            Contents      = 'Indice'
            TocHint       = 'Fare clic con il tasto destro e scegliere “Aggiorna campo” (oppure F9) per generare l''indice.'
            BPLabel       = 'Linea guida Veeam'
            FoundLabel    = 'Situazione rilevata'
            RatingH       = 'Valutazione'
            RecoH         = 'Raccomandazione'
            RulesH        = 'Controlli automatici'
            Manual        = 'Verifica manuale / intervista'
            RefsLabel     = 'Riferimenti'
            NoteLabel     = 'Nota per il consulente (eliminare prima della consegna): '
            Select        = '[Seleziona]'
            RecoPh        = 'Descrivere l''azione consigliata'
            Footer        = 'Veeam Assessment – Riservato'
            Page          = 'Pagina'
            Priorities    = @('Alta', 'Media', 'Bassa')
            Severity      = @{ Critical = 'Critica'; High = 'Alta'; Medium = 'Media'; Low = 'Bassa'; Info = 'Info' }
            MapH          = @('ID', 'Controllo', 'Severità', 'Sezione')
            Lang          = 'it-IT'
        }
        en = @{
            DocTitle      = 'Veeam Backup & Replication'
            DocSubtitle   = 'Health Check & Security Assessment'
            CoverCustomer = 'Customer'
            CoverScope    = 'Environment'
            CoverDate     = 'Date'
            CoverVersion  = 'Document version'
            CoverAuthor   = 'Prepared by'
            CoverClass    = 'Classification'
            Confidential  = 'Confidential – customer internal use'
            Contents      = 'Contents'
            TocHint       = 'Right-click and choose “Update Field” (or press F9) to build the table of contents.'
            BPLabel       = 'Veeam guideline'
            FoundLabel    = 'Current state'
            RatingH       = 'Rating'
            RecoH         = 'Recommendation'
            RulesH        = 'Automated checks'
            Manual        = 'Manual check / interview'
            RefsLabel     = 'References'
            NoteLabel     = 'Consultant note (delete before delivery): '
            Select        = '[Select]'
            RecoPh        = 'Describe the recommended action'
            Footer        = 'Veeam Assessment – Confidential'
            Page          = 'Page'
            Priorities    = @('High', 'Medium', 'Low')
            Severity      = @{ Critical = 'Critical'; High = 'High'; Medium = 'Medium'; Low = 'Low'; Info = 'Info' }
            MapH          = @('ID', 'Check', 'Severity', 'Section')
            Lang          = 'en-GB'
        }
    }

    Blocks = @(
        # ------------------------------------------------------------------ front matter
        @{ K = 'cover' }
        @{ K = 'h1'; NoNum = $true; it = 'Informazioni sul documento'; en = 'Document information' }
        @{ K = 'note'
           it = 'I testi evidenziati in giallo tra parentesi quadre sono segnaposto da compilare. Le valutazioni si scelgono dal menu a tendina. I box “Linea guida Veeam” riassumono la best practice ufficiale e possono restare nel documento consegnato. Le sezioni non pertinenti vanno marcate N/A o eliminate. A fine stesura aggiornare l''indice (F9) ed eliminare queste note.'
           en = 'Yellow-highlighted text in square brackets is a placeholder to fill in. Ratings are picked from the drop-down. The “Veeam guideline” boxes summarise the official best practice and can stay in the delivered document. Mark sections that do not apply as N/A or delete them. When done, update the table of contents (F9) and delete these notes.' }
        @{ K = 'h2'; NoNum = $true; it = 'Riservatezza'; en = 'Confidentiality' }
        @{ K = 'p'
           it = 'Le informazioni contenute in questo documento sono riservate e di proprietà di [[Partner]]; sono destinate esclusivamente a [[Cliente]] per finalità di valutazione. Nessuna parte del documento può essere riprodotta o trasmessa, in qualsiasi forma e con qualsiasi mezzo, senza il consenso scritto di [[Partner]]. [[Partner]] si adopera affinché le informazioni siano corrette ma non si assume responsabilità per eventuali errori od omissioni. Tutti i marchi citati appartengono ai rispettivi proprietari.'
           en = 'The information in this document is confidential and the property of [[Partner]]; it is intended solely for [[Customer]] for assessment purposes. No part of this document may be reproduced or transmitted in any form or by any means without the written consent of [[Partner]]. [[Partner]] makes every effort to ensure the information is accurate but accepts no liability for errors or omissions. All trademarks belong to their respective owners.' }
        @{ K = 'h2'; NoNum = $true; it = 'Contatti'; en = 'Contacts' }
        @{ K = 'table'; W = @(22, 20, 20, 22, 16)
           it = @(@('Azienda', 'Nome', 'Ruolo', 'E-mail', 'Telefono'),
                  @('[[Partner]]', '[[Nome]]', 'Lead Consultant', '[[E-mail]]', '[[Telefono]]'),
                  @('[[Cliente]]', '[[Nome]]', '[[IT Manager]]', '[[E-mail]]', '[[Telefono]]'))
           en = @(@('Company', 'Name', 'Role', 'E-mail', 'Phone'),
                  @('[[Partner]]', '[[Name]]', 'Lead Consultant', '[[E-mail]]', '[[Phone]]'),
                  @('[[Customer]]', '[[Name]]', '[[IT Manager]]', '[[E-mail]]', '[[Phone]]')) }
        @{ K = 'h2'; NoNum = $true; it = 'Revisioni del documento'; en = 'Document review' }
        @{ K = 'table'; W = @(12, 16, 24, 24, 24)
           it = @(@('Versione', 'Data', 'Autore', 'Approvato da', 'Emesso da'),
                  @('1.0', '[[gg/mm/aaaa]]', '[[Nome]]', '[[Nome]]', '[[Partner]]'))
           en = @(@('Version', 'Date', 'Author', 'Approved by', 'Issued by'),
                  @('1.0', '[[dd/mm/yyyy]]', '[[Name]]', '[[Name]]', '[[Partner]]')) }
        @{ K = 'h2'; NoNum = $true; it = 'Storico delle modifiche'; en = 'Change history' }
        @{ K = 'table'; W = @(12, 18, 70)
           it = @(@('Versione', 'Data', 'Modifiche'), @('1.0', '[[gg/mm/aaaa]]', 'Prima emissione del report di assessment'))
           en = @(@('Version', 'Date', 'Changes'), @('1.0', '[[dd/mm/yyyy]]', 'First issue of the assessment report')) }
        @{ K = 'h2'; NoNum = $true; it = 'Documenti di riferimento'; en = 'Reference documents' }
        @{ K = 'table'; W = @(12, 18, 70)
           it = @(@('Versione', 'Data', 'Documento'),
                  @('[[x.y]]', '[[gg/mm/aaaa]]', 'Report automatico VeeamVBRAssessment (Report_IT.html, Findings.csv)'),
                  @('—', '—', 'Veeam Backup & Replication Best Practice Guide – https://bp.veeam.com/vbr'),
                  @('—', '—', 'Veeam Security Best Practice Guide – https://bp.veeam.com/security'),
                  @('[[x.y]]', '[[gg/mm/aaaa]]', '[[Altri documenti forniti dal cliente]]'))
           en = @(@('Version', 'Date', 'Document'),
                  @('[[x.y]]', '[[dd/mm/yyyy]]', 'VeeamVBRAssessment automated report (Report_EN.html, Findings.csv)'),
                  @('—', '—', 'Veeam Backup & Replication Best Practice Guide – https://bp.veeam.com/vbr'),
                  @('—', '—', 'Veeam Security Best Practice Guide – https://bp.veeam.com/security'),
                  @('[[x.y]]', '[[dd/mm/yyyy]]', '[[Other documents provided by the customer]]')) }
        @{ K = 'toc' }

        # ------------------------------------------------------------------ 1. Introduction
        @{ K = 'h1'; it = 'Introduzione'; en = 'Introduction' }
        @{ K = 'h2'; it = 'Contesto e obiettivi'; en = 'Background and objectives' }
        @{ K = 'p'
           it = '[[Cliente]] ha richiesto a [[Partner]] un assessment dell''ambiente di protezione dati basato su Veeam Backup & Replication, con l''obiettivo di valutarne la sicurezza, la resilienza e l''aderenza alle best practice ufficiali Veeam, e di ottenere un piano di remediation prioritizzato.'
           en = '[[Customer]] asked [[Partner]] to assess its Veeam Backup & Replication data protection environment, in order to evaluate its security, resilience and alignment with Veeam''s official best practices, and to obtain a prioritised remediation plan.' }
        @{ K = 'p'
           it = 'Questo Health Check & Security Assessment confronta la configurazione attuale con le linee guida pubblicate da Veeam nella **Veeam Backup & Replication Best Practice Guide** e nella **Veeam Security Best Practice Guide**, evidenziando le aree in cui è possibile ridurre il rischio, aumentare l''efficienza e migliorare la capacità di ripristino.'
           en = 'This Health Check & Security Assessment compares the current configuration with the guidelines published by Veeam in the **Veeam Backup & Replication Best Practice Guide** and the **Veeam Security Best Practice Guide**, highlighting where risk can be reduced, efficiency increased and recoverability improved.' }
        @{ K = 'h2'; it = 'Perimetro'; en = 'Scope' }
        @{ K = 'table'; W = @(30, 70)
           it = @(@('Elemento', 'Dettaglio'),
                  @('Backup server in perimetro', '[[FQDN backup server, versione]]'),
                  @('Siti / datacenter', '[[Elenco siti]]'),
                  @('Workload protetti', '[[VMware / Hyper-V / fisici / NAS / cloud]]'),
                  @('Fuori perimetro', '[[Esclusioni concordate]]'))
           en = @(@('Item', 'Detail'),
                  @('Backup servers in scope', '[[Backup server FQDN, version]]'),
                  @('Sites / datacenters', '[[List of sites]]'),
                  @('Protected workloads', '[[VMware / Hyper-V / physical / NAS / cloud]]'),
                  @('Out of scope', '[[Agreed exclusions]]')) }
        @{ K = 'h2'; it = 'Metodologia'; en = 'Methodology' }
        @{ K = 'p'
           it = 'L''assessment combina tre fonti di informazione:'
           en = 'The assessment combines three sources of information:' }
        @{ K = 'bullets'
           it = @('**Raccolta automatica** tramite lo strumento VeeamVBRAssessment, eseguito in sola lettura sul backup server: configurazione VBR, job, repository, sicurezza del sistema operativo e risultati del Veeam Security & Compliance Analyzer.',
                  '**Interviste** con il personale IT del cliente per gli aspetti non rilevabili automaticamente (SLA, processi, segmentazione di rete, sicurezza fisica, procedure operative).',
                  '**Confronto con le best practice Veeam**: ogni area è valutata rispetto ai capitoli Assess, Design, Build e Operate della guida bp.veeam.com/vbr e ai quattro pilastri della guida bp.veeam.com/security (System Resilience, Least Privilege Access, Assume Breach, Proactive Validation).')
           en = @('**Automated collection** with the VeeamVBRAssessment tool, run read-only on the backup server: VBR configuration, jobs, repositories, operating system security and the Veeam Security & Compliance Analyzer results.',
                  '**Interviews** with the customer''s IT staff for what cannot be collected automatically (SLAs, processes, network segmentation, physical security, operating procedures).',
                  '**Comparison with Veeam best practices**: each area is rated against the Assess, Design, Build and Operate chapters of bp.veeam.com/vbr and the four pillars of bp.veeam.com/security (System Resilience, Least Privilege Access, Assume Breach, Proactive Validation).') }
        @{ K = 'h2'; it = 'Legenda delle valutazioni'; en = 'Rating legend' }
        @{ K = 'table'; W = @(18, 82); Legend = $true
           it = @(@('Valutazione', 'Significato'),
                  @('Good', 'Configurazione allineata alle best practice Veeam. Nessuna azione richiesta.'),
                  @('Attention', 'Scostamento dalle best practice con rischio limitato o mitigato. Intervento consigliato nel medio termine.'),
                  @('Risk', 'Scostamento che espone i dati di backup o la capacità di ripristino a un rischio concreto. Intervento prioritario.'),
                  @('N/A', 'Non applicabile all''ambiente o non verificabile.'))
           en = @(@('Rating', 'Meaning'),
                  @('Good', 'Configuration aligned with Veeam best practices. No action required.'),
                  @('Attention', 'Deviation from best practices with limited or mitigated risk. Action recommended in the medium term.'),
                  @('Risk', 'Deviation that exposes backup data or recoverability to a concrete risk. Priority action.'),
                  @('N/A', 'Not applicable to the environment or not verifiable.')) }
        @{ K = 'p'
           it = 'Nel report automatico gli esiti Pass, Warning e Fail corrispondono rispettivamente a Good, Attention e Risk; la colonna “Controlli automatici” di ogni sezione riporta gli ID dei controlli correlati (vedi Appendice B).'
           en = 'In the automated report the Pass, Warning and Fail outcomes map to Good, Attention and Risk; the “Automated checks” column of each section lists the related check IDs (see Appendix B).' }
        @{ K = 'h2'; it = 'Limitazioni'; en = 'Limitations' }
        @{ K = 'p'
           it = 'Le valutazioni si basano sulla configurazione osservata alla data di raccolta ([[gg/mm/aaaa]]) e sulle informazioni fornite dal cliente. [[Partner]] non ha eseguito test di intrusione né prove di ripristino, salvo dove indicato. Informazioni incomplete o imprecise potranno essere integrate in una revisione successiva del documento.'
           en = 'Ratings are based on the configuration observed at collection time ([[dd/mm/yyyy]]) and on the information provided by the customer. [[Partner]] did not perform penetration tests or restore tests unless stated otherwise. Incomplete or inaccurate information can be addressed in a later revision of this document.' }

        # ------------------------------------------------------------------ 2. Executive summary
        @{ K = 'h1'; it = 'Executive summary'; en = 'Executive summary' }
        @{ K = 'p'
           it = '[[Sintesi in 5-10 righe per il management: stato generale, principali punti di forza, principali rischi e priorità di intervento.]]'
           en = '[[5-10 line summary for management: overall state, main strengths, main risks and priorities.]]' }
        @{ K = 'h2'; it = 'Punteggio complessivo'; en = 'Overall score' }
        @{ K = 'table'; W = @(40, 60)
           it = @(@('Indicatore', 'Valore'),
                  @('Punteggio VeeamVBRAssessment', '[[xx/100 – grado A..E]]'),
                  @('Controlli eseguiti / non superati', '[[nnn / nn]]'),
                  @('Rilievi per severità (Critica / Alta / Media / Bassa)', '[[n / n / n / n]]'),
                  @('Veeam Security & Compliance Analyzer (superati / totali)', '[[nn / nn]]'))
           en = @(@('Indicator', 'Value'),
                  @('VeeamVBRAssessment score', '[[xx/100 – grade A..E]]'),
                  @('Checks run / not passed', '[[nnn / nn]]'),
                  @('Findings by severity (Critical / High / Medium / Low)', '[[n / n / n / n]]'),
                  @('Veeam Security & Compliance Analyzer (passed / total)', '[[nn / nn]]')) }
        @{ K = 'h2'; it = 'Sintesi per area'; en = 'Summary by area' }
        @{ K = 'table'; W = @(40, 18, 42)
           it = @(@('Area', 'Valutazione', 'Nota'),
                  @('Requisiti e SLA', '{rating}', '[[ ]]'),
                  @('Ambiente di produzione', '{rating}', '[[ ]]'),
                  @('Backup server e database', '{rating}', '[[ ]]'),
                  @('Backup proxy', '{rating}', '[[ ]]'),
                  @('Backup repository', '{rating}', '[[ ]]'),
                  @('Job, retention e copie', '{rating}', '[[ ]]'),
                  @('Verifica dei ripristini', '{rating}', '[[ ]]'),
                  @('Monitoraggio e notifiche', '{rating}', '[[ ]]'),
                  @('Resilienza del sistema (hardening, immutabilità)', '{rating}', '[[ ]]'),
                  @('Privilegio minimo (ruoli, MFA, Four-Eyes)', '{rating}', '[[ ]]'),
                  @('Assume breach (segmentazione, crittografia)', '{rating}', '[[ ]]'),
                  @('Validazione proattiva (malware, SIEM)', '{rating}', '[[ ]]'))
           en = @(@('Area', 'Rating', 'Note'),
                  @('Requirements and SLAs', '{rating}', '[[ ]]'),
                  @('Production environment', '{rating}', '[[ ]]'),
                  @('Backup server and database', '{rating}', '[[ ]]'),
                  @('Backup proxies', '{rating}', '[[ ]]'),
                  @('Backup repositories', '{rating}', '[[ ]]'),
                  @('Jobs, retention and copies', '{rating}', '[[ ]]'),
                  @('Recovery verification', '{rating}', '[[ ]]'),
                  @('Monitoring and notifications', '{rating}', '[[ ]]'),
                  @('System resilience (hardening, immutability)', '{rating}', '[[ ]]'),
                  @('Least privilege (roles, MFA, four-eyes)', '{rating}', '[[ ]]'),
                  @('Assume breach (segmentation, encryption)', '{rating}', '[[ ]]'),
                  @('Proactive validation (malware, SIEM)', '{rating}', '[[ ]]')) }
        @{ K = 'h2'; it = 'Rischi prioritari'; en = 'Priority risks' }
        @{ K = 'table'; W = @(6, 34, 44, 16)
           it = @(@('#', 'Rischio', 'Impatto', 'Priorità'),
                  @('1', '[[es. Nessuna copia immutabile o offline]]', '[[es. Un attacco ransomware può cifrare o cancellare tutti i backup]]', '{priority}'),
                  @('2', '[[ ]]', '[[ ]]', '{priority}'),
                  @('3', '[[ ]]', '[[ ]]', '{priority}'),
                  @('4', '[[ ]]', '[[ ]]', '{priority}'),
                  @('5', '[[ ]]', '[[ ]]', '{priority}'))
           en = @(@('#', 'Risk', 'Impact', 'Priority'),
                  @('1', '[[e.g. No immutable or offline copy]]', '[[e.g. A ransomware attack can encrypt or delete every backup]]', '{priority}'),
                  @('2', '[[ ]]', '[[ ]]', '{priority}'),
                  @('3', '[[ ]]', '[[ ]]', '{priority}'),
                  @('4', '[[ ]]', '[[ ]]', '{priority}'),
                  @('5', '[[ ]]', '[[ ]]', '{priority}')) }

        # ------------------------------------------------------------------ 3. Requirements (BP: Assess)
        @{ K = 'h1'; it = 'Requisiti e SLA'; en = 'Requirements and SLAs' }
        @{ K = 'p'
           it = 'Capitolo allineato alla fase **Assess** della guida Veeam: un''architettura di backup si progetta e si valuta a partire dai dati da proteggere e dai livelli di servizio concordati con il business.'
           en = 'This chapter follows the **Assess** phase of the Veeam guide: a backup architecture is designed and evaluated starting from the data to protect and the service levels agreed with the business.' }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/vbr/1_Assessment/A_Data_gathering/Data_gathering.html')
           it = @{ T = 'Inventario dei workload'
                   BP = @('Censire numero e spazio effettivamente occupato di VM, server fisici, NAS e object storage, e misurare il change rate giornaliero a livello di blocco.',
                          '- Non usare lo spazio occupato sullo storage array: deduplica e compressione dell''array falsano il dato.',
                          '- Per NAS e object storage raccogliere dimensione front-end e numero di share o bucket.',
                          '- Strumenti suggeriti: report di Veeam ONE (VM Configuration, VM Change Rate Estimation) o RVTools.')
                   Found = @('[[Compilare la tabella seguente.]]') }
           en = @{ T = 'Workload inventory'
                   BP = @('Count VMs, physical servers, NAS and object storage with their actually used space, and measure the daily block-level change rate.',
                          '- Do not use the array''s used capacity: array deduplication and compression skew the figure.',
                          '- For NAS and object storage collect the front-end size and the number of shares or buckets.',
                          '- Suggested tools: Veeam ONE reports (VM Configuration, VM Change Rate Estimation) or RVTools.')
                   Found = @('[[Fill in the table below.]]') } }
        @{ K = 'table'; W = @(30, 14, 18, 16, 22)
           it = @(@('Tipo di workload', 'Numero', 'Spazio usato', 'Change rate', 'Note'),
                  @('VM VMware vSphere', '[[ ]]', '[[TB]]', '[[%/giorno]]', '[[ ]]'),
                  @('VM Microsoft Hyper-V', '[[ ]]', '[[TB]]', '[[%/giorno]]', '[[ ]]'),
                  @('Server fisici (Windows/Linux)', '[[ ]]', '[[TB]]', '[[%/giorno]]', '[[ ]]'),
                  @('NAS / file share', '[[ ]]', '[[TB]]', '[[%/giorno]]', '[[ ]]'),
                  @('Database applicativi (SQL, Oracle, SAP HANA)', '[[ ]]', '[[TB]]', '[[%/giorno]]', '[[ ]]'),
                  @('Cloud / SaaS (Microsoft 365, AWS, Azure)', '[[ ]]', '[[TB]]', '[[%/giorno]]', '[[ ]]'))
           en = @(@('Workload type', 'Count', 'Used space', 'Change rate', 'Notes'),
                  @('VMware vSphere VMs', '[[ ]]', '[[TB]]', '[[%/day]]', '[[ ]]'),
                  @('Microsoft Hyper-V VMs', '[[ ]]', '[[TB]]', '[[%/day]]', '[[ ]]'),
                  @('Physical servers (Windows/Linux)', '[[ ]]', '[[TB]]', '[[%/day]]', '[[ ]]'),
                  @('NAS / file shares', '[[ ]]', '[[TB]]', '[[%/day]]', '[[ ]]'),
                  @('Application databases (SQL, Oracle, SAP HANA)', '[[ ]]', '[[TB]]', '[[%/day]]', '[[ ]]'),
                  @('Cloud / SaaS (Microsoft 365, AWS, Azure)', '[[ ]]', '[[TB]]', '[[%/day]]', '[[ ]]')) }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/vbr/1_Assessment/A_SLA_Definition/SLA_Definition.html')
           it = @{ T = 'SLA, RPO e RTO'
                   BP = @('Gli SLA devono essere formalizzati per iscritto e approvati dal management. Devono definire finestre di backup, frequenza, numero di copie (3-2-1 o requisiti normativi), tempi di ripristino attesi e vincoli di compliance.',
                          '- Esempio di classificazione: Tier 1 con RPO inferiore a 15 minuti; Tier 2 con RTO 2 ore e RPO 4 ore; Tier 3 con RTO 4 ore e RPO 24 ore.')
                   Found = @('[[Indicare se esistono SLA formalizzati e compilare la tabella per tier.]]') }
           en = @{ T = 'SLAs, RPO and RTO'
                   BP = @('SLAs must be written down and signed off by management. They define backup windows, frequency, number of copies (3-2-1 or regulatory), expected restore times and compliance constraints.',
                          '- Example tiers: Tier 1 with RPO under 15 minutes; Tier 2 with RTO 2 hours and RPO 4 hours; Tier 3 with RTO 4 hours and RPO 24 hours.')
                   Found = @('[[State whether formal SLAs exist and fill in the table per tier.]]') } }
        @{ K = 'table'; W = @(12, 28, 12, 12, 18, 18)
           it = @(@('Tier', 'Workload', 'RPO', 'RTO', 'Retention', 'Copie / offsite'),
                  @('1', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]'),
                  @('2', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]'),
                  @('3', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]'))
           en = @(@('Tier', 'Workloads', 'RPO', 'RTO', 'Retention', 'Copies / offsite'),
                  @('1', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]'),
                  @('2', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]'),
                  @('3', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]')) }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/vbr/1_Assessment/A_SLA_Definition/SLA_Definition.html')
           it = @{ T = 'Requisiti di retention e compliance'
                   BP = @('I requisiti di conservazione a lungo termine e i vincoli normativi o di governance (es. NIS2, GDPR, ISO 27001, normative di settore) fanno parte della definizione degli SLA e determinano retention, GFS, immutabilità e copie offsite.')
                   Found = @('[[Requisiti normativi applicabili, retention richieste, eventuali obblighi di archiviazione.]]') }
           en = @{ T = 'Retention and compliance requirements'
                   BP = @('Long-term retention requirements and regulatory or governance constraints (e.g. NIS2, GDPR, ISO 27001, industry regulations) are part of the SLA definition and drive retention, GFS, immutability and offsite copies.')
                   Found = @('[[Applicable regulations, required retention, any archiving obligations.]]') } }

        # ------------------------------------------------------------------ 4. Production environment
        @{ K = 'h1'; it = 'Ambiente di produzione'; en = 'Production environment' }
        @{ K = 'h2'; it = 'Ambiente virtuale'; en = 'Virtual environment' }
        @{ K = 'p'
           it = 'L''infrastruttura virtuale in perimetro è [[nome]]; il backup server è [[FQDN]].'
           en = 'The virtual infrastructure in scope is [[name]]; the backup server is [[FQDN]].' }
        @{ K = 'table'; W = @(30, 70)
           it = @(@('Componente', 'Dettaglio / versione'),
                  @('vCenter / SCVMM', '[[FQDN, versione e build]]'),
                  @('Host ESXi / Hyper-V ([[n]])', '[[Versione e build]]'),
                  @('Numero di VM', '[[ ]]'),
                  @('Registrazione in VBR tramite FQDN', '[[Sì / No]]'))
           en = @(@('Component', 'Detail / version'),
                  @('vCenter / SCVMM', '[[FQDN, version and build]]'),
                  @('ESXi / Hyper-V hosts ([[n]])', '[[Version and build]]'),
                  @('Number of VMs', '[[ ]]'),
                  @('Registered in VBR by FQDN', '[[Yes / No]]')) }
        @{ K = 'h2'; it = 'Ambiente fisico'; en = 'Physical environment' }
        @{ K = 'p'; it = '[[Server fisici protetti con Veeam Agent, sistemi operativi, protection group.]]'; en = '[[Physical servers protected with Veeam Agent, operating systems, protection groups.]]' }
        @{ K = 'h2'; it = 'Cloud e SaaS'; en = 'Cloud and SaaS' }
        @{ K = 'p'; it = '[[Workload in cloud pubblico o SaaS e relativa protezione, oppure N/A.]]'; en = '[[Public cloud or SaaS workloads and how they are protected, or N/A.]]' }
        @{ K = 'h2'; it = 'Storage primario'; en = 'Primary storage' }
        @{ K = 'p'; it = '[[Storage array di produzione, integrazione con snapshot (Storage Integration), protocolli.]]'; en = '[[Production storage arrays, snapshot integration (storage integration), protocols.]]' }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/vbr/3_Build_structures/B_Other/dns_resolution.html')
           it = @{ T = 'Rete e risoluzione dei nomi'
                   BP = @('Tutti i componenti Veeam devono risolversi correttamente via DNS (diretta e inversa) e vanno registrati in VBR tramite FQDN. Larghezza di banda e regole di throttling vanno dimensionate sulle finestre di backup.')
                   Found = @('[[Velocità LAN/WAN, link tra siti, throttling, risoluzione DNS dei componenti.]]') }
           en = @{ T = 'Network and name resolution'
                   BP = @('All Veeam components must resolve correctly through DNS (forward and reverse) and be registered in VBR by FQDN. Bandwidth and throttling rules must be sized on the backup windows.')
                   Found = @('[[LAN/WAN speed, inter-site links, throttling, DNS resolution of the components.]]') } }

        # ------------------------------------------------------------------ 5. Veeam infrastructure design (BP: Design / Build)
        @{ K = 'h1'; it = 'Infrastruttura Veeam'; en = 'Veeam infrastructure' }
        @{ K = 'p'
           it = 'Capitolo allineato alle fasi **Design** e **Build** della guida Veeam.'
           en = 'This chapter follows the **Design** and **Build** phases of the Veeam guide.' }
        @{ K = 'h2'; it = 'Componenti'; en = 'Components' }
        @{ K = 'table'; W = @(44, 14, 42)
           it = @(@('Componente', 'Quantità', 'Note'),
                  @('Backup server', '[[1]]', '[[FQDN, versione]]'),
                  @('Backup proxy', '[[ ]]', '[[ ]]'),
                  @('Managed server', '[[ ]]', '[[ ]]'),
                  @('Backup repository', '[[ ]]', '[[ ]]'),
                  @('Scale-out backup repository', '[[ ]]', '[[ ]]'),
                  @('Object storage repository', '[[ ]]', '[[ ]]'),
                  @('Hardened repository (Linux / Veeam Infrastructure Appliance)', '[[ ]]', '[[ ]]'),
                  @('WAN accelerator', '[[ ]]', '[[ ]]'),
                  @('Tape server / library', '[[ ]]', '[[ ]]'),
                  @('Enterprise Manager / Veeam ONE', '[[ ]]', '[[ ]]'),
                  @('SureBackup virtual lab / application group', '[[ ]]', '[[ ]]'),
                  @('Licenze a istanza (totali / usate)', '[[ ]]', '[[ ]]'))
           en = @(@('Component', 'Count', 'Notes'),
                  @('Backup server', '[[1]]', '[[FQDN, version]]'),
                  @('Backup proxies', '[[ ]]', '[[ ]]'),
                  @('Managed servers', '[[ ]]', '[[ ]]'),
                  @('Backup repositories', '[[ ]]', '[[ ]]'),
                  @('Scale-out backup repositories', '[[ ]]', '[[ ]]'),
                  @('Object storage repositories', '[[ ]]', '[[ ]]'),
                  @('Hardened repositories (Linux / Veeam Infrastructure Appliance)', '[[ ]]', '[[ ]]'),
                  @('WAN accelerators', '[[ ]]', '[[ ]]'),
                  @('Tape servers / libraries', '[[ ]]', '[[ ]]'),
                  @('Enterprise Manager / Veeam ONE', '[[ ]]', '[[ ]]'),
                  @('SureBackup virtual labs / application groups', '[[ ]]', '[[ ]]'),
                  @('Instance licenses (total / used)', '[[ ]]', '[[ ]]')) }
        @{ K = 'check'; Rules = 'HST-021, HST-022, INF-003'
           Refs = @('https://bp.veeam.com/vbr/3_Build_structures/B_Veeam_Components/B_VBR_Server/Backup_Server.html',
                    'https://bp.veeam.com/vbr/2_Design_Structures/D_Veeam_Components/D_VBR_server/backup_server.html')
           it = @{ T = 'Backup server'
                   BP = @('Dimensionamento minimo del backup server: **8 core e 16 GB di RAM**. Regola pratica: **1 core e 5 GB di RAM ogni 10 job in esecuzione contemporanea** (backup copy, log backup e tape contano come job continui).',
                          '- Database di configurazione su disco SSD veloce; prevedere circa 3 GB di log ogni 100 istanze protette per ciclo di 24 ore e 10 GB di catalogo ogni 100 VM.',
                          '- In scenari multi-sito con replica o CDP preferire il modello scale-out, per tenere il traffico di backup nel sito primario.',
                          '- Evitare di usare il backup server come proxy o repository se non in ambienti piccoli.')
                   Found = @('[[Hostname, sistema operativo, vCPU, RAM, dischi, job concorrenti nel picco, ruoli ospitati.]]') }
           en = @{ T = 'Backup server'
                   BP = @('Minimum backup server sizing: **8 cores and 16 GB RAM**. Rule of thumb: **1 core and 5 GB RAM per 10 concurrently running jobs** (backup copy, log backup and tape count as continuous jobs).',
                          '- Configuration database on fast SSD storage; plan about 3 GB of logs per 100 protected instances per 24-hour cycle and 10 GB of catalog per 100 VMs.',
                          '- In multi-site scenarios with replication or CDP prefer the scale-out model, to keep backup traffic in the primary site.',
                          '- Avoid using the backup server as proxy or repository except in small environments.')
                   Found = @('[[Hostname, operating system, vCPU, RAM, disks, peak concurrent jobs, hosted roles.]]') } }
        @{ K = 'check'; Rules = 'PLT-001, PLT-002, PLT-006, SCA-31'
           Refs = @('https://www.veeam.com/kb2680', 'https://helpcenter.veeam.com/docs/backup/vsphere/update_notification.html')
           it = @{ T = 'Versione software e aggiornamenti Veeam'
                   BP = @('Mantenere Veeam Backup & Replication sull''ultima versione supportata, con le patch cumulative installate, e abilitare il controllo automatico degli aggiornamenti. Il Security & Compliance Analyzer verifica che il backup server sia aggiornato.')
                   Found = @('[[Versione e build installate, ultima build disponibile, componenti non aggiornati.]]') }
           en = @{ T = 'Software version and Veeam updates'
                   BP = @('Keep Veeam Backup & Replication on the latest supported version with cumulative patches installed, and enable automatic update checks. The Security & Compliance Analyzer verifies that the backup server is up to date.')
                   Found = @('[[Installed version and build, latest available build, outdated components.]]') } }
        @{ K = 'check'; Rules = 'PLT-005, SCA-32'
           Refs = @('https://bp.veeam.com/vbr/2_Design_Structures/D_Veeam_Components/D_VBR_DB/database.html')
           it = @{ T = 'Database di configurazione'
                   BP = @('PostgreSQL è il motore predefinito e consigliato dalla v13 (anche per installazioni Windows di grandi dimensioni) ed è l''unico supportato dalla Veeam Software Appliance.',
                          '- Ospitare il database sullo stesso server dei componenti VBR, su storage flash veloce.',
                          '- Ottimizzare PostgreSQL con il cmdlet Set-VBRPSQLDatabaseServerLimits.',
                          '- SQL Server Express è limitato a 10 GB; backup server ed Enterprise Manager devono usare lo stesso motore.')
                   Found = @('[[Motore, versione, posizione, dimensione del database, esito del controllo PostgreSQL dell''Analyzer.]]') }
           en = @{ T = 'Configuration database'
                   BP = @('PostgreSQL is the default and recommended engine since v13 (also for large Windows installations) and the only one supported by the Veeam Software Appliance.',
                          '- Host the database on the same server as the VBR components, on fast flash storage.',
                          '- Tune PostgreSQL with the Set-VBRPSQLDatabaseServerLimits cmdlet.',
                          '- SQL Server Express is limited to 10 GB; backup servers and Enterprise Manager must use the same engine.')
                   Found = @('[[Engine, version, location, database size, Analyzer PostgreSQL check outcome.]]') } }
        @{ K = 'check'; Rules = 'PLT-003, PLT-004'
           Refs = @('https://helpcenter.veeam.com/docs/backup/vsphere/licensing.html')
           it = @{ T = 'Licenza e supporto'
                   BP = @('Verificare validità della licenza, scadenza del contratto di supporto e margine di istanze disponibili rispetto alla crescita prevista.')
                   Found = @('[[Compilare la tabella.]]') }
           en = @{ T = 'License and support'
                   BP = @('Check license validity, support contract expiry and the instance headroom against expected growth.')
                   Found = @('[[Fill in the table.]]') } }
        @{ K = 'table'; W = @(35, 65)
           it = @(@('Parametro', 'Dettaglio'), @('Intestatario', '[[ ]]'), @('Edizione', '[[ ]]'), @('Tipo', '[[Rental / Perpetual]]'), @('Stato', '[[ ]]'), @('Scadenza licenza / supporto', '[[ ]]'), @('Istanze totali / usate', '[[ ]]'))
           en = @(@('Parameter', 'Detail'), @('Licensed to', '[[ ]]'), @('Edition', '[[ ]]'), @('Type', '[[Rental / Perpetual]]'), @('Status', '[[ ]]'), @('License / support expiry', '[[ ]]'), @('Instances total / used', '[[ ]]')) }
        @{ K = 'check'; Rules = 'INF-001, INF-002, INF-003, INF-004, SCA-16'
           Refs = @('https://bp.veeam.com/vbr/2_Design_Structures/D_Veeam_Components/D_backup_proxies/vmware_proxies.html')
           it = @{ T = 'Backup proxy'
                   BP = @('Dimensionare i proxy con la formula Veeam: **core necessari = (dati sorgente in MB / finestra di backup in secondi) / throughput per core**; per gli incrementali si moltiplica la dimensione sorgente per il change rate.',
                          '- Throughput di riferimento per core (full / incrementale, MB/s): virtuale verso block 230 / 85; virtuale verso object 125 / 85; fisico verso block 250 / 250; fisico verso object 150 / 150.',
                          '- **2 task per core** fisico o vCPU e circa 2 GB di RAM per core.',
                          '- Almeno **due proxy per sito** per la ridondanza; lasciare capacità di riserva per i ripristini.',
                          '- In modalità network (NBD) cifrare il traffico host-proxy (NBDSSL).')
                   Found = @('[[Numero e tipo di proxy, transport mode, task massimi, risultato del calcolo di dimensionamento.]]') }
           en = @{ T = 'Backup proxies'
                   BP = @('Size proxies with the Veeam formula: **required cores = (source data in MB / backup window in seconds) / throughput per core**; for incrementals multiply the source size by the change rate.',
                          '- Reference throughput per core (full / incremental, MB/s): virtual to block 230 / 85; virtual to object 125 / 85; physical to block 250 / 250; physical to object 150 / 150.',
                          '- **2 tasks per physical core** or vCPU and about 2 GB RAM per core.',
                          '- At least **two proxies per site** for redundancy; keep spare capacity for restores.',
                          '- In network mode (NBD) encrypt host-to-proxy traffic (NBDSSL).')
                   Found = @('[[Number and type of proxies, transport mode, max tasks, sizing calculation result.]]') } }
        @{ K = 'table'; W = @(34, 22, 16, 14, 14)
           it = @(@('Proxy', 'Tipo', 'Transport mode', 'Task max', 'Stato'), @('[[ ]]', '[[VMware Windows/Linux]]', '[[ ]]', '[[ ]]', '[[ ]]'))
           en = @(@('Proxy', 'Type', 'Transport mode', 'Max tasks', 'Status'), @('[[ ]]', '[[VMware Windows/Linux]]', '[[ ]]', '[[ ]]', '[[ ]]')) }
        @{ K = 'check'; Rules = 'REP-001, REP-002, REP-003, REP-004, REP-005, REP-006'
           Refs = @('https://bp.veeam.com/vbr/2_Design_Structures/D_Veeam_Components/D_backup_repositories/block.html',
                    'https://bp.veeam.com/vbr/2_Design_Structures/D_Veeam_Components/D_backup_repositories/deduplication.html',
                    'https://bp.veeam.com/vbr/2_Design_Structures/D_Veeam_Components/D_backup_repositories/storeonce.html')
           it = @{ T = 'Backup repository'
                   BP = @('Preferire storage locale per gli hardened repository (Veeam Infrastructure Appliance o Linux con XFS), controller RAID con cache protetta e RAID 6/60 per i repository capacitivi; usare scale-out backup repository per ridurre il dominio di guasto.',
                          '- Un repository Windows/ReFS non può essere immutabile: abbinarlo a una copia su target immutabile.',
                          '- Appliance di deduplica (StoreOnce, Data Domain, ExaGrid): usare la modalità integrata (es. Catalyst), unica che consente l''immutabilità, con più gateway server e blocchi da 4 MB; non abilitare la cifratura Veeam at-rest che annulla la deduplica.',
                          '- Evitare share SMB/NFS generiche e la deduplica di Windows Server come repository primario.')
                   Found = @('[[Compilare la tabella.]]') }
           en = @{ T = 'Backup repositories'
                   BP = @('Prefer local storage for hardened repositories (Veeam Infrastructure Appliance or Linux with XFS), a RAID controller with protected cache and RAID 6/60 for capacity repositories; use scale-out backup repositories to reduce the failure domain.',
                          '- A Windows/ReFS repository cannot be immutable: pair it with a copy on an immutable target.',
                          '- Deduplication appliances (StoreOnce, Data Domain, ExaGrid): use integrated mode (e.g. Catalyst), the only one that allows immutability, with several gateway servers and 4 MB blocks; do not enable Veeam at-rest encryption, which defeats deduplication.',
                          '- Avoid generic SMB/NFS shares and Windows Server deduplication as primary repositories.')
                   Found = @('[[Fill in the table.]]') } }
        @{ K = 'table'; W = @(26, 22, 13, 13, 10, 16)
           it = @(@('Repository', 'Tipo / integrazione', 'Totale', 'Libero', 'Uso', 'Immutabile'), @('[[ ]]', '[[ ]]', '[[TB]]', '[[TB]]', '[[%]]', '[[Sì / No – giorni]]'))
           en = @(@('Repository', 'Type / integration', 'Total', 'Free', 'Used', 'Immutable'), @('[[ ]]', '[[ ]]', '[[TB]]', '[[TB]]', '[[%]]', '[[Yes / No – days]]')) }
        @{ K = 'check'; Rules = 'HST-026'
           Refs = @('https://bp.veeam.com/security/System-Resilience/Control-Plane-Hardening.html')
           it = @{ T = 'Componenti aggiuntivi e software installato'
                   BP = @('Il backup server deve ospitare solo i componenti necessari. Disinstallare Enterprise Manager se non usato, disabilitare il servizio vPower NFS se SureBackup, Instant Recovery e il ripristino file non-Windows non sono usati, e rimuovere ruoli proxy e repository predefiniti non utilizzati.')
                   Found = @('[[Software e ruoli Windows installati, componenti Veeam presenti (Enterprise Manager, Veeam ONE, tape, WAN accelerator).]]') }
           en = @{ T = 'Additional components and installed software'
                   BP = @('The backup server should host only what is needed. Uninstall Enterprise Manager if unused, disable the vPower NFS service if SureBackup, Instant Recovery and non-Windows file restore are not used, and remove unused default proxy and repository roles.')
                   Found = @('[[Installed software and Windows roles, Veeam components present (Enterprise Manager, Veeam ONE, tape, WAN accelerator).]]') } }

        # ------------------------------------------------------------------ 6. Operations (BP: Operate)
        @{ K = 'h1'; it = 'Operatività'; en = 'Operations' }
        @{ K = 'p'
           it = 'Capitolo allineato alla fase **Operate** della guida Veeam.'
           en = 'This chapter follows the **Operate** phase of the Veeam guide.' }
        @{ K = 'check'; Rules = 'JOB-001, JOB-002, JOB-003, JOB-004, JOB-008, SCA-12'
           Refs = @('https://bp.veeam.com/vbr/4_Operations/O_Veeam_Jobs/O_backup_jobs/backup_job_methods.html')
           it = @{ T = 'Job di backup'
                   BP = @('Usare forward incremental con synthetic o active full periodici, oppure forever forward incremental. Il reverse incremental è deprecato e non selezionabile per i nuovi job dalla v13; la retention è solo temporale (giorni).',
                          '- Impatto I/O sul repository: forward incremental e active full 1 scrittura; forever forward incremental 3 I/O; synthetic full 2 I/O. Con ReFS/XFS usare Fast Clone.',
                          '- Massimo 2 task concorrenti per core su proxy e repository.',
                          '- Tenere sotto controllo tasso di successo, job in errore e job abilitati che non girano.')
                   Found = @('[[Numero di job per tipo, metodo di backup, tasso di successo ultimi 30 giorni, job in errore.]]') }
           en = @{ T = 'Backup jobs'
                   BP = @('Use forward incremental with periodic synthetic or active fulls, or forever forward incremental. Reverse incremental is deprecated and cannot be selected for new jobs since v13; retention is time-based only (days).',
                          '- Repository I/O impact: forward incremental and active full 1 write; forever forward incremental 3 I/O; synthetic full 2 I/O. Use Fast Clone with ReFS/XFS.',
                          '- At most 2 concurrent tasks per core on proxies and repositories.',
                          '- Keep an eye on success rate, failing jobs and enabled jobs that do not run.')
                   Found = @('[[Number of jobs by type, backup method, 30-day success rate, failing jobs.]]') } }
        @{ K = 'table'; W = @(40, 15, 45)
           it = @(@('Tipo di job', 'Numero', 'Note'), @('Backup VM', '[[ ]]', '[[ ]]'), @('Backup agent', '[[ ]]', '[[ ]]'), @('File share / NAS', '[[ ]]', '[[ ]]'), @('Applicazioni (plug-in, log)', '[[ ]]', '[[ ]]'), @('Backup copy', '[[ ]]', '[[ ]]'), @('Replica / CDP', '[[ ]]', '[[ ]]'), @('SureBackup', '[[ ]]', '[[ ]]'), @('Tape', '[[ ]]', '[[ ]]'))
           en = @(@('Job type', 'Count', 'Notes'), @('VM backup', '[[ ]]', '[[ ]]'), @('Agent backup', '[[ ]]', '[[ ]]'), @('File share / NAS', '[[ ]]', '[[ ]]'), @('Applications (plug-ins, logs)', '[[ ]]', '[[ ]]'), @('Backup copy', '[[ ]]', '[[ ]]'), @('Replication / CDP', '[[ ]]', '[[ ]]'), @('SureBackup', '[[ ]]', '[[ ]]'), @('Tape', '[[ ]]', '[[ ]]')) }
        @{ K = 'check'; Rules = 'JOB-007'
           Refs = @('https://bp.veeam.com/vbr/4_Operations/O_Veeam_Jobs/O_backup_jobs/guest_processing.html')
           it = @{ T = 'Guest processing e application-aware'
                   BP = @('Abilitare l''application-aware processing dove servono consistenza VSS, troncamento dei log o ripristini granulari (Active Directory, SQL Server, Exchange, Oracle), non indiscriminatamente su tutte le VM Windows.',
                          '- Il guest agent persistente evita l''uso delle porte 135/445 (usa 6160 e 6173).',
                          '- Preferire gMSA o account dedicati a privilegio minimo per l''accesso ai guest.')
                   Found = @('[[Job con application-aware, account usati, applicazioni critiche senza processing.]]') }
           en = @{ T = 'Guest processing and application-aware'
                   BP = @('Enable application-aware processing where VSS consistency, log truncation or item-level restores are needed (Active Directory, SQL Server, Exchange, Oracle), not indiscriminately on every Windows VM.',
                          '- The persistent guest agent avoids ports 135/445 (it uses 6160 and 6173).',
                          '- Prefer gMSA or dedicated least-privilege accounts for guest access.')
                   Found = @('[[Jobs with application-aware processing, accounts used, critical applications without processing.]]') } }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/vbr/1_Assessment/A_SLA_Definition/SLA_Definition.html')
           it = @{ T = 'Finestra di backup e schedulazione'
                   BP = @('Le schedulazioni devono rispettare la finestra di backup e gli RPO definiti negli SLA, distribuendo il carico per non superare la capacità di proxy e repository.')
                   Found = @('[[Fasce orarie, sovrapposizioni, job fuori finestra, RPO effettivo rispetto a quello richiesto.]]') }
           en = @{ T = 'Backup window and scheduling'
                   BP = @('Schedules must fit the backup window and the RPOs defined in the SLAs, spreading the load so that proxy and repository capacity is not exceeded.')
                   Found = @('[[Time slots, overlaps, jobs outside the window, actual vs required RPO.]]') } }
        @{ K = 'check'; Rules = 'JOB-005, JOB-006'
           Refs = @('https://helpcenter.veeam.com/docs/backup/vsphere/gfs_retention_policy.html')
           it = @{ T = 'Retention e GFS'
                   BP = @('La retention operativa deve coprire il tempo di rilevamento di un incidente; la conservazione a lungo termine va gestita con policy GFS (settimanali, mensili, annuali) coerenti con i requisiti di compliance.')
                   Found = @('[[Retention per tipo di job, policy GFS, coerenza con i requisiti.]]') }
           en = @{ T = 'Retention and GFS'
                   BP = @('Operational retention must cover the time it takes to detect an incident; long-term retention is handled with GFS policies (weekly, monthly, yearly) consistent with compliance requirements.')
                   Found = @('[[Retention by job type, GFS policies, consistency with requirements.]]') } }
        @{ K = 'check'; Rules = 'RES-004, RES-005, ENC-002'
           Refs = @('https://bp.veeam.com/vbr/4_Operations/O_Veeam_Jobs/O_backup_copy_jobs/backup_copy_job.html')
           it = @{ T = 'Backup copy'
                   BP = @('I backup copy job realizzano la seconda copia richiesta dalla regola 3-2-1-1-0. La modalità immediata (predefinita) copia ogni nuovo restore point subito dopo il job sorgente; la modalità periodica lavora a schedulazione in forever incremental. Le copie verso target esterni o cloud vanno cifrate.')
                   Found = @('[[Job di copia presenti, target, modalità, cifratura, job di backup senza copia secondaria.]]') }
           en = @{ T = 'Backup copy'
                   BP = @('Backup copy jobs provide the second copy required by the 3-2-1-1-0 rule. Immediate mode (default) copies each new restore point right after the source job; periodic mode runs on a schedule in forever incremental. Copies to external or cloud targets must be encrypted.')
                   Found = @('[[Existing copy jobs, targets, mode, encryption, backup jobs without a secondary copy.]]') } }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/vbr/4_Operations/O_Veeam_Jobs/O_replication_jobs/replication_jobs.html')
           it = @{ T = 'Replica e CDP'
                   BP = @('La replica (o la CDP per RPO di secondi) serve a ridurre l''RTO dei workload critici. In scenari multi-sito valutare il modello scale-out del backup server e i proxy di sorgente e destinazione.')
                   Found = @('[[Job di replica / policy CDP, sito di destinazione, piano di failover documentato e testato.]]') }
           en = @{ T = 'Replication and CDP'
                   BP = @('Replication (or CDP for RPOs of seconds) reduces RTO for critical workloads. In multi-site scenarios consider the scale-out backup server model and source and target proxies.')
                   Found = @('[[Replication jobs / CDP policies, target site, documented and tested failover plan.]]') } }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/vbr/Support/S_Agents/agent_mgmt.html')
           it = @{ T = 'Backup agent e protection group'
                   BP = @('I server fisici e i workload non virtualizzati vanno gestiti centralmente da VBR tramite protection group, con job agent gestiti dal backup server.')
                   Found = @('[[Compilare la tabella dei protection group.]]') }
           en = @{ T = 'Agent backup and protection groups'
                   BP = @('Physical servers and non-virtualised workloads should be managed centrally from VBR through protection groups, with agent jobs managed by the backup server.')
                   Found = @('[[Fill in the protection group table.]]') } }
        @{ K = 'table'; W = @(28, 18, 24, 16, 14)
           it = @(@('Nome', 'Tipo', 'Contenitore', 'Schedulazione', 'Abilitato'), @('[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]'))
           en = @(@('Name', 'Type', 'Container', 'Schedule', 'Enabled'), @('[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]', '[[ ]]')) }
        @{ K = 'check'; Rules = 'RES-006, RES-007'
           Refs = @('https://bp.veeam.com/vbr/4_Operations/O_Veeam_Jobs/surebackup_jobs/',
                    'https://bp.veeam.com/vbr/2_Design_Structures/D_Veeam_Components/D_SureBackup/SureBackup.html')
           it = @{ T = 'Verifica dei ripristini (SureBackup)'
                   BP = @('La “0” della regola 3-2-1-1-0 richiede backup verificati senza errori di ripristino.',
                          '- Job SureBackup piccoli (meno di 20 macchine) dedicati alle VM critiche, distribuiti nei giorni della settimana.',
                          '- Selezione casuale per coprire nel tempo tutto il parco (es. 100 VM al giorno coprono 3.000 VM in 30 giorni).',
                          '- Abilitare l''health check periodico dei backup.')
                   Found = @('[[Job SureBackup, virtual lab, frequenza, ultimi esiti, test di ripristino documentati.]]') }
           en = @{ T = 'Recovery verification (SureBackup)'
                   BP = @('The “0” of the 3-2-1-1-0 rule requires verified backups with no recovery errors.',
                          '- Small SureBackup jobs (under 20 machines) dedicated to critical VMs, spread across weekdays.',
                          '- Random selection to cover the whole estate over time (e.g. 100 VMs a day cover 3,000 VMs in 30 days).',
                          '- Enable periodic backup health checks.')
                   Found = @('[[SureBackup jobs, virtual labs, frequency, latest results, documented restore tests.]]') } }
        @{ K = 'check'; Rules = 'CFG-001, CFG-002, CFG-003, CFG-004, CFG-005, SCA-09, SCA-15'
           Refs = @('https://bp.veeam.com/security/System-Resilience/Control-Plane-Hardening.html',
                    'https://helpcenter.veeam.com/docs/backup/vsphere/vbr_config.html')
           it = @{ T = 'Backup della configurazione'
                   BP = @('Il configuration backup deve essere pianificato, **cifrato** e salvato fuori dal backup server, su un repository resiliente o offsite. Per impostazione predefinita viene salvato su C:\: va spostato quando si aggiunge un repository.')
                   Found = @('[[Schedulazione, punti di ripristino, target, cifratura, ultimo esito.]]') }
           en = @{ T = 'Configuration backup'
                   BP = @('The configuration backup must be scheduled, **encrypted** and stored off the backup server, on a resilient or offsite repository. By default it goes to C:\: move it when a repository is added.')
                   Found = @('[[Schedule, restore points, target, encryption, last result.]]') } }
        @{ K = 'check'; Rules = 'MON-001, MON-002, MON-004, MON-005, MON-006, SCA-08'
           Refs = @('https://bp.veeam.com/security/Proactive-Validation/End-to-End-Visibility.html',
                    'https://helpcenter.veeam.com/docs/backup/vsphere/email_notification_settings.html')
           it = @{ T = 'Notifiche e monitoraggio'
                   BP = @('Abilitare le notifiche e-mail (con connessione SMTP cifrata) e le notifiche globali su spazio e supporto; monitorare job e infrastruttura con Veeam ONE o con lo strumento di monitoraggio aziendale, includendo l''esito dei job e non solo la disponibilità dei server.')
                   Found = @('[[Notifiche configurate, destinatari, strumento di monitoraggio, cosa viene monitorato.]]') }
           en = @{ T = 'Notifications and monitoring'
                   BP = @('Enable e-mail notifications (over encrypted SMTP) and global space and support notifications; monitor jobs and infrastructure with Veeam ONE or the corporate monitoring tool, including job results and not only server availability.')
                   Found = @('[[Configured notifications, recipients, monitoring tool, what is monitored.]]') } }
        @{ K = 'check'; Rules = 'HST-002, HST-003, HST-023'
           Refs = @('https://bp.veeam.com/security/System-Resilience/Control-Plane-Hardening.html')
           it = @{ T = 'Aggiornamenti del sistema operativo'
                   BP = @('Sistemi operativi dei componenti Veeam supportati e aggiornati con cadenza almeno mensile; sugli hardened repository automatizzare il patching. La Veeam Software Appliance semplifica il patching del sistema.')
                   Found = @('[[Versione OS, ultimo aggiornamento installato, processo di patching, riavvii pendenti.]]') }
           en = @{ T = 'Operating system updates'
                   BP = @('Operating systems of Veeam components supported and patched at least monthly; automate patching on hardened repositories. The Veeam Software Appliance simplifies OS patching.')
                   Found = @('[[OS version, last installed update, patching process, pending reboots.]]') } }

        # ------------------------------------------------------------------ 7. Security (BP security guide)
        @{ K = 'h1'; it = 'Sicurezza'; en = 'Security' }
        @{ K = 'p'
           it = 'Il capitolo segue i quattro pilastri della **Veeam Security Best Practice Guide**: resilienza del sistema, accesso con privilegio minimo, presunzione di violazione (assume breach) e validazione proattiva.'
           en = 'This chapter follows the four pillars of the **Veeam Security Best Practice Guide**: system resilience, least privilege access, assume breach and proactive validation.' }
        @{ K = 'h2'; Group = $true; it = 'Resilienza del sistema'; en = 'System resilience' }
        @{ K = 'check'; Rules = 'HST-002, HST-024, HST-025'
           Refs = @('https://bp.veeam.com/security/System-Resilience/Control-Plane-Hardening.html',
                    'https://bp.veeam.com/security/System-Resilience/Secure-by-Design.html')
           it = @{ T = 'Piattaforma del backup server'
                   BP = @('Per le nuove installazioni Veeam raccomanda la **Veeam Software Appliance**: sistema preconfigurato e hardened, patching semplificato e superficie di attacco ridotta. Windows resta necessario dove non esiste un percorso di migrazione supportato o per Cloud Connect.')
                   Found = @('[[Piattaforma attuale (Windows / appliance), Secure Boot, cifratura dei dischi, valutazione di una migrazione all''appliance.]]') }
           en = @{ T = 'Backup server platform'
                   BP = @('For new deployments Veeam recommends the **Veeam Software Appliance**: a pre-configured, hardened system with simpler patching and a reduced attack surface. Windows is still needed where there is no supported migration path or for Cloud Connect.')
                   Found = @('[[Current platform (Windows / appliance), Secure Boot, disk encryption, assessment of a move to the appliance.]]') } }
        @{ K = 'check'; Rules = 'HST-005, HST-006, HST-007, HST-008, HST-009, HST-010, HST-011, HST-012, HST-013, HST-014, HST-015, HST-016, HST-017, HST-018, HST-027, HST-028'
           Refs = @('https://bp.veeam.com/security/System-Resilience/Control-Plane-Hardening.html')
           it = @{ T = 'Hardening del control plane'
                   BP = @('Ridurre la superficie di attacco del backup server e del database di configurazione:',
                          '- Windows Firewall attivo con le sole porte necessarie; RDP disabilitato se non indispensabile.',
                          '- Disabilitare protocolli e servizi non necessari (SMBv1, TLS/SSL obsoleti, LLMNR, NetBIOS, WPAD, Remote Registry, WinRM, Windows Script Host, Print Spooler, PowerShell 2.0).',
                          '- Proteggere le credenziali in memoria (LSA protection, Credential Guard, WDigest disabilitato) e abilitare la firma SMB.',
                          '- Non affidarsi a porte non standard come misura di sicurezza.')
                   Found = @('[[Esito dei controlli di hardening del sistema operativo (vedi report automatico).]]') }
           en = @{ T = 'Control plane hardening'
                   BP = @('Reduce the attack surface of the backup server and the configuration database:',
                          '- Windows Firewall enabled with only the required ports; RDP disabled unless essential.',
                          '- Disable unneeded protocols and services (SMBv1, legacy TLS/SSL, LLMNR, NetBIOS, WPAD, Remote Registry, WinRM, Windows Script Host, Print Spooler, PowerShell 2.0).',
                          '- Protect in-memory credentials (LSA protection, Credential Guard, WDigest disabled) and enable SMB signing.',
                          '- Do not rely on non-standard ports as a security measure.')
                   Found = @('[[Outcome of the operating system hardening checks (see automated report).]]') } }
        @{ K = 'check'; Rules = 'HST-001, SCA-10'
           Refs = @('https://bp.veeam.com/security/System-Resilience/Control-Plane-Hardening/Workgroup-or-Domain.html')
           it = @{ T = 'Dominio o workgroup'
                   BP = @('Ordine di preferenza indicato da Veeam: **foresta Active Directory di management dedicata con MFA**, poi workgroup separato su rete dedicata. L''adesione dei componenti di backup al **dominio di produzione** è indicata come non accettabile. La Veeam Software Appliance usa account locali e non si unisce al dominio.')
                   Found = @('[[Appartenenza a dominio di backup server, proxy e repository.]]') }
           en = @{ T = 'Domain or workgroup'
                   BP = @('Order of preference given by Veeam: **dedicated management Active Directory forest with MFA**, then a separate workgroup on a dedicated network. Joining backup components to the **production domain** is described as not acceptable. The Veeam Software Appliance uses local accounts and does not join a domain.')
                   Found = @('[[Domain membership of backup server, proxies and repositories.]]') } }
        @{ K = 'check'; Rules = 'HST-004'
           Refs = @('https://www.veeam.com/kb1999')
           it = @{ T = 'Antivirus ed esclusioni'
                   BP = @('Proteggere i componenti Veeam con una soluzione antimalware/EDR configurando le esclusioni indicate da Veeam (KB1999), per evitare rallentamenti e blocchi dei job; sui mount server aggiungere yara64.exe alla allow-list.')
                   Found = @('[[Prodotto installato, stato, esclusioni configurate.]]') }
           en = @{ T = 'Antivirus and exclusions'
                   BP = @('Protect Veeam components with an antimalware/EDR solution configured with the exclusions documented by Veeam (KB1999), to avoid job slowdowns and failures; on mount servers add yara64.exe to the allow-list.')
                   Found = @('[[Installed product, status, configured exclusions.]]') } }
        @{ K = 'check'; Rules = 'RES-001, RES-002, RES-003, SCA-06, SCA-20, SCA-29, SCA-30, SCA-33'
           Refs = @('https://bp.veeam.com/security/System-Resilience/Backup-Data-Hardening/Immutability.html',
                    'https://helpcenter.veeam.com/docs/backup/vsphere/immutability.html')
           it = @{ T = 'Immutabilità dei backup'
                   BP = @('Almeno una copia dei backup deve essere immutabile (WORM).',
                          '- Hardened repository, preferibilmente come Veeam Infrastructure Appliance, su server fisico non usato come proxy.',
                          '- SSH disabilitato dopo la configurazione, nessun uso interattivo di root, sudoers ristretto, patching automatizzato.',
                          '- Proteggere la gestione out-of-band (iDRAC, iLO, IPMI) con firewall e MFA.',
                          '- Sincronizzazione oraria autenticata (NTS, RFC 8915): manipolare l''orologio può accorciare la retention.',
                          '- Object storage con Object Lock in modalità compliance; appliance di deduplica solo in modalità integrata.')
                   Found = @('[[Repository immutabili presenti, periodo di immutabilità, job senza copia immutabile.]]') }
           en = @{ T = 'Backup immutability'
                   BP = @('At least one backup copy must be immutable (WORM).',
                          '- Hardened repository, preferably as Veeam Infrastructure Appliance, on a physical server not used as a proxy.',
                          '- SSH disabled after setup, no interactive root use, narrow sudoers, automated patching.',
                          '- Protect out-of-band management (iDRAC, iLO, IPMI) with firewall rules and MFA.',
                          '- Authenticated time synchronisation (NTS, RFC 8915): tampering with the clock can shorten retention.',
                          '- Object storage with Object Lock in compliance mode; deduplication appliances only in integrated mode.')
                   Found = @('[[Immutable repositories in place, immutability period, jobs without an immutable copy.]]') } }
        @{ K = 'check'; Rules = 'RES-001, RES-004, SCA-11'
           Refs = @('https://www.veeam.com/blog/321-backup-rule.html',
                    'https://bp.veeam.com/security/Assume-Breach/Segmentation.html')
           it = @{ T = 'Regola 3-2-1-1-0 e copie offsite'
                   BP = @('**3** copie dei dati, su **2** supporti diversi, **1** copia offsite, **1** copia offline, air-gapped o immutabile, **0** errori nei test di ripristino. Almeno una copia deve essere isolata dalla rete o protetta da una finestra temporale.')
                   Found = @('[[Numero di copie, supporti, copia offsite, copia air-gapped/immutabile, esito dei test.]]') }
           en = @{ T = '3-2-1-1-0 rule and offsite copies'
                   BP = @('**3** copies of the data, on **2** different media, **1** offsite copy, **1** offline, air-gapped or immutable copy, **0** errors in restore tests. At least one copy must be air-gapped or time-boxed.')
                   Found = @('[[Number of copies, media, offsite copy, air-gapped/immutable copy, test results.]]') } }

        @{ K = 'h2'; Group = $true; it = 'Accesso con privilegio minimo'; en = 'Least privilege access' }
        @{ K = 'check'; Rules = 'ACC-001, ACC-002, HST-019'
           Refs = @('https://bp.veeam.com/security/Least-Privilege-Access/Granular-Roles-Restricted-Backup-Admin.html',
                    'https://bp.veeam.com/security/Least-Privilege-Access/IAM-Best-Practices.html')
           it = @{ T = 'Ruoli e utenti Veeam'
                   BP = @('Assegnare i ruoli Veeam a utenti o gruppi dedicati secondo il principio del privilegio minimo, evitando il gruppo BUILTIN\Administrators come Backup Administrator e limitando i membri del gruppo Administrators locale.')
                   Found = @('[[Compilare la tabella.]]') }
           en = @{ T = 'Veeam users and roles'
                   BP = @('Assign Veeam roles to dedicated users or groups following least privilege, avoiding BUILTIN\Administrators as Backup Administrator and limiting members of the local Administrators group.')
                   Found = @('[[Fill in the table.]]') } }
        @{ K = 'table'; W = @(46, 18, 36)
           it = @(@('Nome', 'Tipo', 'Ruolo'), @('[[ ]]', '[[Utente / Gruppo]]', '[[ ]]'))
           en = @(@('Name', 'Type', 'Role'), @('[[ ]]', '[[User / Group]]', '[[ ]]')) }
        @{ K = 'check'; Rules = 'SCA-05'
           Refs = @('https://bp.veeam.com/security/Least-Privilege-Access/Multi-Factor-Authentication.html')
           it = @{ T = 'Autenticazione a più fattori (MFA)'
                   BP = @('L''MFA per la console VBR è disabilitata per impostazione predefinita e va abilitata. VBR supporta TOTP (funziona anche offline); se l''identity provider applica già l''MFA è consigliato il SAML. Sull''appliance il ruolo Security Officer richiede sempre MFA.')
                   Found = @('[[MFA abilitata globalmente, utenti esclusi, account di servizio.]]') }
           en = @{ T = 'Multi-factor authentication (MFA)'
                   BP = @('MFA for the VBR console is off by default and must be enabled. VBR supports TOTP (works offline); if the identity provider already enforces MFA, SAML is recommended. On the appliance the Security Officer role always requires MFA.')
                   Found = @('[[MFA enabled globally, excluded users, service accounts.]]') } }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/security/Least-Privilege-Access/Segregation-of-Duties.html')
           it = @{ T = 'Four-Eyes Authorization e segregazione dei compiti'
                   BP = @('La Four-Eyes Authorization richiede l''approvazione di un secondo utente per le operazioni sensibili (es. cancellazione di backup o modifiche ai ruoli); l''elenco delle operazioni è definito da Veeam. Sull''appliance l''approvatore è il Security Officer.')
                   Found = @('[[Stato della Four-Eyes Authorization, approvatori, auto-rifiuto delle richieste.]]') }
           en = @{ T = 'Four-eyes authorization and segregation of duties'
                   BP = @('Four-eyes authorization requires a second user to approve sensitive operations (e.g. deleting backups or changing roles); the list of operations is defined by Veeam. On the appliance the approver is the Security Officer.')
                   Found = @('[[Four-eyes authorization state, approvers, auto-reject of pending requests.]]') } }
        @{ K = 'table'; W = @(60, 40)
           it = @(@('Opzione', 'Impostazione'), @('MFA abilitata globalmente', '[[Sì / No]]'), @('Auto logoff per inattività', '[[Sì / No – minuti]]'), @('Four-Eyes Authorization abilitata', '[[Sì / No]]'), @('Auto-rifiuto approvazioni pendenti dopo', '[[giorni]]'))
           en = @(@('Option', 'Setting'), @('MFA enabled globally', '[[Yes / No]]'), @('Auto logoff on inactivity', '[[Yes / No – minutes]]'), @('Four-eyes authorization enabled', '[[Yes / No]]'), @('Auto-reject pending approvals after', '[[days]]')) }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/security/Least-Privilege-Access/IAM-Best-Practices.html')
           it = @{ T = 'Auto logoff della console'
                   BP = @('Configurare la disconnessione automatica della console VBR dopo un periodo di inattività, per evitare sessioni amministrative lasciate aperte.')
                   Found = @('[[Impostazione attuale.]]') }
           en = @{ T = 'Console auto logoff'
                   BP = @('Configure automatic logoff of the VBR console after a period of inactivity, so administrative sessions are not left open.')
                   Found = @('[[Current setting.]]') } }
        @{ K = 'check'; Rules = 'ACC-003, ACC-004, ACC-005, HST-020, SCA-14, SCA-23, SCA-27, SCA-28, SCA-35'
           Refs = @('https://bp.veeam.com/security/Least-Privilege-Access/IAM-Best-Practices.html')
           it = @{ T = 'Account di servizio e credenziali salvate'
                   BP = @('Credenziali salvate in VBR dedicate, a privilegio minimo, con password complesse e ruotate periodicamente; evitare account generici o di dominio altamente privilegiati. Per i server Linux usare l''autenticazione a chiave SSH e la verifica manuale delle fingerprint. I servizi Veeam girano come LocalSystem.')
                   Found = @('[[Numero di credenziali, età delle password, account privilegiati, policy di trust Linux.]]') }
           en = @{ T = 'Service accounts and stored credentials'
                   BP = @('Credentials stored in VBR should be dedicated, least-privilege, with complex passwords rotated regularly; avoid generic or highly privileged domain accounts. For Linux servers use SSH key authentication and manual fingerprint verification. Veeam services run as LocalSystem.')
                   Found = @('[[Number of credentials, password age, privileged accounts, Linux trust policy.]]') } }
        @{ K = 'check'; Rules = 'HST-006'
           Refs = @('https://bp.veeam.com/security/System-Resilience/Control-Plane-Hardening.html')
           it = @{ T = 'Accesso alla console VBR'
                   BP = @('Installare la console su postazioni amministrative dedicate (PAW) in una zona sicura, invece di accedere al backup server via RDP.')
                   Found = @('[[Da dove viene usata la console (jump host, PAW, RDP sul server).]]') }
           en = @{ T = 'VBR console access'
                   BP = @('Install the console on dedicated privileged access workstations (PAW) in a secure zone, instead of logging on to the backup server over RDP.')
                   Found = @('[[Where the console is used from (jump host, PAW, RDP on the server).]]') } }

        @{ K = 'h2'; Group = $true; it = 'Assume breach'; en = 'Assume breach' }
        @{ K = 'check'; Rules = 'HST-005'
           Refs = @('https://bp.veeam.com/security/Assume-Breach/Segmentation.html',
                    'https://helpcenter.veeam.com/docs/backup/vsphere/used_ports.html')
           it = @{ T = 'Segmentazione di rete'
                   BP = @('Modello a zone (Untrusted, DMZ, Management, Trusted, Restricted, Audit): comunicazione solo tra zone adiacenti, sulle sole porte necessarie, con default-deny. Dalla v13.1 il trasporto dati usa la sola porta 6162 al posto dell''intervallo 2500-3300.')
                   Found = @('[[VLAN/zone dei componenti Veeam, firewall tra le zone, isolamento dei repository.]]') }
           en = @{ T = 'Network segmentation'
                   BP = @('Zone model (Untrusted, DMZ, Management, Trusted, Restricted, Audit): communication only between adjacent zones, on required ports only, default-deny. Since v13.1 data transport uses port 6162 only instead of the 2500-3300 range.')
                   Found = @('[[VLANs/zones of Veeam components, firewalls between zones, repository isolation.]]') } }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/security/Assume-Breach/Segmentation.html')
           it = @{ T = 'Connettività Internet'
                   BP = @('Limitare l''accesso a Internet dei componenti di backup ai soli endpoint necessari (aggiornamenti, licenze, object storage cloud) tramite proxy o regole firewall; la navigazione libera dal backup server va evitata.')
                   Found = @('[[Accesso a Internet di backup server e repository, eventuale proxy.]]') }
           en = @{ T = 'Internet connectivity'
                   BP = @('Limit Internet access of backup components to the required endpoints only (updates, licensing, cloud object storage) through a proxy or firewall rules; free browsing from the backup server must be avoided.')
                   Found = @('[[Internet access of backup server and repositories, any proxy in place.]]') } }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/security/System-Resilience/Backup-Data-Hardening/Immutability.html')
           it = @{ T = 'Gestione out-of-band (iDRAC / iLO / IPMI)'
                   BP = @('Le interfacce di gestione remota dei server di backup e dei repository permettono di aggirare il sistema operativo: vanno isolate in una rete di management, protette da firewall e MFA, con firmware aggiornato e credenziali non predefinite.')
                   Found = @('[[Rete, credenziali e firmware delle interfacce out-of-band.]]') }
           en = @{ T = 'Out-of-band management (iDRAC / iLO / IPMI)'
                   BP = @('Remote management interfaces of backup servers and repositories can bypass the operating system: isolate them in a management network, protect them with firewall rules and MFA, keep firmware updated and change default credentials.')
                   Found = @('[[Network, credentials and firmware of out-of-band interfaces.]]') } }
        @{ K = 'check'; Rules = 'ENC-001, ENC-002, ENC-003, ENC-004, SCA-13, SCA-22, SCA-34'
           Refs = @('https://bp.veeam.com/security/Assume-Breach/Encryption.html',
                    'https://bp.veeam.com/vbr/Support/S_Encryption/overview.html')
           it = @{ T = 'Crittografia'
                   BP = @('Cifrare i backup (AES-256) dove i dati escono dal perimetro protetto: copie offsite, cloud, tape, capacity e archive tier. Il traffico tra componenti usa TLS 1.3 con mutual TLS; per il traffico su reti private serve una regola di traffico esplicita. Sulle appliance di deduplica usare la cifratura lato appliance.')
                   Found = @('[[Job cifrati, regole di traffico, cifratura di capacity/archive tier e tape.]]') }
           en = @{ T = 'Encryption'
                   BP = @('Encrypt backups (AES-256) wherever data leaves the protected perimeter: offsite copies, cloud, tape, capacity and archive tiers. Traffic between components uses TLS 1.3 with mutual TLS; traffic over private networks needs an explicit traffic rule. On deduplication appliances use appliance-side encryption.')
                   Found = @('[[Encrypted jobs, traffic rules, capacity/archive tier and tape encryption.]]') } }
        @{ K = 'check'; Rules = 'ENC-005, SCA-07'
           Refs = @('https://bp.veeam.com/security/Assume-Breach/Encryption.html')
           it = @{ T = 'Password Loss Protection e gestione delle chiavi'
                   BP = @('Abilitare la Password Loss Protection (richiede Enterprise Manager) e la cifratura del configuration backup. Con un KMS esterno (KMIP) le chiavi sono protette con RSA-4096. Veeam non ruota automaticamente le chiavi dei job basate su password: definire una procedura di rotazione e custodia.')
                   Found = @('[[Password Loss Protection, KMS, procedura di custodia delle password di cifratura.]]') }
           en = @{ T = 'Password loss protection and key management'
                   BP = @('Enable password loss protection (requires Enterprise Manager) and configuration backup encryption. With an external KMS (KMIP) keys are wrapped with RSA-4096. Veeam does not rotate password-based job keys automatically: define a rotation and custody procedure.')
                   Found = @('[[Password loss protection, KMS, custody procedure for encryption passwords.]]') } }
        @{ K = 'check'; Rules = 'ACC-006, ACC-007, HST-009'
           Refs = @('https://bp.veeam.com/security/Assume-Breach/Encryption.html',
                    'https://helpcenter.veeam.com/docs/backup/vsphere/backup_server_certificate.html')
           it = @{ T = 'Certificati e TLS'
                   BP = @('Usare un certificato valido per il backup server (preferibilmente emesso da una CA interna), disabilitare i protocolli SSL/TLS obsoleti e valutare la modalità FIPS dove richiesta. Dalla v13.1 è disponibile lo scambio chiavi post-quantum (ML-KEM) per TLS.')
                   Found = @('[[Certificato in uso, emittente, scadenza, protocolli abilitati, FIPS.]]') }
           en = @{ T = 'Certificates and TLS'
                   BP = @('Use a valid certificate for the backup server (preferably issued by an internal CA), disable legacy SSL/TLS protocols and consider FIPS mode where required. Since v13.1 post-quantum key exchange (ML-KEM) is available for TLS.')
                   Found = @('[[Certificate in use, issuer, expiry, enabled protocols, FIPS.]]') } }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/security/System-Resilience/Backup-Data-Hardening/Immutability.html')
           it = @{ T = 'Sincronizzazione oraria sicura (NTP)'
                   BP = @('Tutti i componenti devono avere l''ora sincronizzata da fonti affidabili, preferibilmente con NTP autenticato (NTS): sugli hardened repository un orologio manipolato può ridurre il periodo di immutabilità.')
                   Found = @('[[Sorgenti NTP di backup server, proxy e repository, uso di NTS.]]') }
           en = @{ T = 'Secure time synchronisation (NTP)'
                   BP = @('All components must sync time from trusted sources, preferably with authenticated NTP (NTS): on hardened repositories a tampered clock can shorten the immutability period.')
                   Found = @('[[NTP sources of backup server, proxies and repositories, use of NTS.]]') } }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/security/Assume-Breach/Defense-in-Depth.html')
           it = @{ T = 'Nomenclatura dell''infrastruttura di backup'
                   BP = @('Raccomandazione del consulente, coerente con il principio di difesa in profondità: nomi host, account e job “parlanti” (es. contenenti “veeam” o “backup”) aiutano un attaccante a individuare i sistemi di backup. Valutare nomi neutri per i nuovi componenti.')
                   Found = @('[[Convenzione di naming attuale.]]') }
           en = @{ T = 'Backup infrastructure naming'
                   BP = @('Consultant recommendation, consistent with defense in depth: self-describing host, account and job names (e.g. containing “veeam” or “backup”) help an attacker find the backup systems. Consider neutral names for new components.')
                   Found = @('[[Current naming convention.]]') } }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/security/Assume-Breach/Education-Training.html')
           it = @{ T = 'Formazione e consapevolezza'
                   BP = @('Il personale che gestisce il backup deve essere formato sulle procedure di ripristino e di risposta agli incidenti, con esercitazioni periodiche.')
                   Found = @('[[Formazione Veeam del personale, runbook di ripristino, esercitazioni.]]') }
           en = @{ T = 'Education and training'
                   BP = @('Staff operating the backup environment must be trained on recovery and incident response procedures, with periodic drills.')
                   Found = @('[[Veeam training of staff, recovery runbooks, drills.]]') } }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/security/Assume-Breach/Defense-in-Depth.html')
           it = @{ T = 'Sicurezza fisica'
                   BP = @('I server di backup e i repository devono trovarsi in locali ad accesso controllato e registrato; i supporti offline (tape, dischi rimovibili) vanno custoditi in un luogo sicuro e separato.')
                   Found = @('[[Locali, controllo accessi, custodia dei supporti offline.]]') }
           en = @{ T = 'Physical security'
                   BP = @('Backup servers and repositories must be in rooms with controlled and logged access; offline media (tape, removable disks) must be stored in a secure, separate location.')
                   Found = @('[[Rooms, access control, custody of offline media.]]') } }

        @{ K = 'h2'; Group = $true; it = 'Validazione proattiva'; en = 'Proactive validation' }
        @{ K = 'check'; Rules = 'MON-003, HST-029'
           Refs = @('https://bp.veeam.com/security/Proactive-Validation/Continuous-Activity-Monitoring.html',
                    'https://bp.veeam.com/security/Proactive-Validation/External-Security-Tool-Integration.html')
           it = @{ T = 'Monitoraggio delle attività e integrazione SIEM'
                   BP = @('Inviare eventi Veeam e log di sicurezza a un SIEM tramite syslog, monitorare in continuo le attività amministrative e integrare gli strumenti di sicurezza esterni (es. Veeam Incident API per marcare restore point infetti da XDR/EDR).')
                   Found = @('[[Syslog/SIEM configurato, eventi monitorati, dimensione dei log di sicurezza.]]') }
           en = @{ T = 'Activity monitoring and SIEM integration'
                   BP = @('Send Veeam events and security logs to a SIEM through syslog, continuously monitor administrative activity and integrate external security tools (e.g. Veeam Incident API to mark infected restore points from XDR/EDR).')
                   Found = @('[[Syslog/SIEM configured, monitored events, security log size.]]') } }
        @{ K = 'check'; Rules = 'MAL-001, MAL-002, MAL-003, MAL-004, MAL-005'
           Refs = @('https://bp.veeam.com/security/Proactive-Validation/Threat-Detection.html',
                    'https://helpcenter.veeam.com/docs/backup/vsphere/malware_detection.html')
           it = @{ T = 'Rilevamento malware'
                   BP = @('Rilevare le minacce in ogni fase:',
                          '- analisi inline dell''entropia durante il backup e analisi delle attività sospette sul file system (indicizzazione guest);',
                          '- Scan Backup dei restore point e regole YARA;',
                          '- Secure Restore prima di ripristinare in produzione;',
                          '- gestione tempestiva degli eventi di malware rilevati e test periodici del rilevamento.')
                   Found = @('[[Funzionalità abilitate, eventi aperti, uso di YARA / Scan Backup / Secure Restore.]]') }
           en = @{ T = 'Malware detection'
                   BP = @('Detect threats at every stage:',
                          '- inline entropy analysis during backup and suspicious file system activity analysis (guest indexing);',
                          '- Scan Backup of restore points and YARA rules;',
                          '- Secure Restore before restoring to production;',
                          '- prompt handling of detected malware events and periodic detection tests.')
                   Found = @('[[Enabled features, open events, use of YARA / Scan Backup / Secure Restore.]]') } }
        @{ K = 'check'; Rules = ''
           Refs = @('https://bp.veeam.com/security/Proactive-Validation/Threat-Detection/Clean-Room-Recovery.html')
           it = @{ T = 'Clean room recovery e piano di DR'
                   BP = @('Il piano di disaster recovery deve prevedere il ripristino in un ambiente isolato (clean room) con verifica malware dei dati prima del rientro in produzione, ed essere testato periodicamente.')
                   Found = @('[[Esistenza di un piano DR / cyber recovery, ambiente di clean room, ultimo test.]]') }
           en = @{ T = 'Clean room recovery and DR plan'
                   BP = @('The disaster recovery plan must include recovery into an isolated environment (clean room) with malware verification of the data before returning to production, and be tested periodically.')
                   Found = @('[[Existence of a DR / cyber recovery plan, clean room environment, last test.]]') } }
        @{ K = 'check'; Rules = 'SCA-01..SCA-38'
           Refs = @('https://helpcenter.veeam.com/docs/backup/vsphere/best_practices_analyzer.html')
           it = @{ T = 'Veeam Security & Compliance Analyzer'
                   BP = @('Lo strumento integrato in VBR verifica la configurazione rispetto alle raccomandazioni di sicurezza Veeam. Va eseguito periodicamente e i controlli non superati vanno risolti o motivati.')
                   Found = @('[[Riepilogo: controlli superati / non superati / non applicabili; elenco dei non superati nella tabella.]]') }
           en = @{ T = 'Veeam Security & Compliance Analyzer'
                   BP = @('The tool built into VBR checks the configuration against Veeam''s security recommendations. Run it periodically and fix or justify the checks that do not pass.')
                   Found = @('[[Summary: passed / not passed / not applicable; list the failed ones in the table.]]') } }
        @{ K = 'table'; W = @(12, 58, 30)
           it = @(@('Codice', 'Controllo', 'Esito / nota'), @('[[SCA-xx]]', '[[ ]]', '[[ ]]'))
           en = @(@('Code', 'Check', 'Result / note'), @('[[SCA-xx]]', '[[ ]]', '[[ ]]')) }

        # ------------------------------------------------------------------ 8. Remediation
        @{ K = 'h1'; it = 'Piano di remediation'; en = 'Remediation plan' }
        @{ K = 'p'
           it = 'Il seguente piano raccoglie le azioni che [[Partner]] propone a [[Cliente]] per migliorare sicurezza, resilienza ed efficienza dell''ambiente di backup, ordinate per priorità.'
           en = 'The following plan lists the actions [[Partner]] proposes to [[Customer]] to improve the security, resilience and efficiency of the backup environment, ordered by priority.' }
        @{ K = 'table'; W = @(5, 14, 24, 27, 12, 8, 10)
           it = @(@('#', 'Area', 'Rilievo e rischio', 'Azione proposta', 'Priorità', 'Effort', 'Sezione'),
                  @('1', '[[ ]]', '[[ ]]', '[[ ]]', '{priority}', '[[gg]]', '[[x.y]]'),
                  @('2', '[[ ]]', '[[ ]]', '[[ ]]', '{priority}', '[[gg]]', '[[x.y]]'),
                  @('3', '[[ ]]', '[[ ]]', '[[ ]]', '{priority}', '[[gg]]', '[[x.y]]'))
           en = @(@('#', 'Area', 'Finding and risk', 'Proposed action', 'Priority', 'Effort', 'Section'),
                  @('1', '[[ ]]', '[[ ]]', '[[ ]]', '{priority}', '[[days]]', '[[x.y]]'),
                  @('2', '[[ ]]', '[[ ]]', '[[ ]]', '{priority}', '[[days]]', '[[x.y]]'),
                  @('3', '[[ ]]', '[[ ]]', '[[ ]]', '{priority}', '[[days]]', '[[x.y]]')) }
        @{ K = 'h2'; it = 'Roadmap'; en = 'Roadmap' }
        @{ K = 'table'; W = @(24, 76)
           it = @(@('Orizzonte', 'Interventi'),
                  @('Breve termine (0-30 giorni)', '[[Rischi critici: es. MFA, immutabilità, cifratura del configuration backup]]'),
                  @('Medio termine (1-3 mesi)', '[[es. segmentazione, hardening, SureBackup]]'),
                  @('Lungo termine (3-12 mesi)', '[[es. migrazione alla Veeam Software Appliance, revisione architetturale]]'))
           en = @(@('Horizon', 'Actions'),
                  @('Short term (0-30 days)', '[[Critical risks: e.g. MFA, immutability, configuration backup encryption]]'),
                  @('Medium term (1-3 months)', '[[e.g. segmentation, hardening, SureBackup]]'),
                  @('Long term (3-12 months)', '[[e.g. move to the Veeam Software Appliance, architecture review]]')) }

        # ------------------------------------------------------------------ 9. Target design
        @{ K = 'h1'; it = 'Architettura di riferimento'; en = 'Reference architecture' }
        @{ K = 'p'
           it = '[[Descrizione e schema dell''architettura target proposta (high level design), con evidenza di zone di rete, copie primarie, copie immutabili/offsite e flussi di replica.]]'
           en = '[[Description and diagram of the proposed target architecture (high level design), showing network zones, primary copies, immutable/offsite copies and replication flows.]]' }
        @{ K = 'note'
           it = 'Inserire qui lo schema (Inserisci > Immagini). Per il dimensionamento fare riferimento ai capitoli Design e Build di bp.veeam.com/vbr.'
           en = 'Insert the diagram here (Insert > Pictures). For sizing refer to the Design and Build chapters of bp.veeam.com/vbr.' }

        # ------------------------------------------------------------------ 10. Conclusions
        @{ K = 'h1'; it = 'Conclusioni'; en = 'Conclusions' }
        @{ K = 'p'; it = '[[Conclusioni e prossimi passi.]]'; en = '[[Conclusions and next steps.]]' }
        @{ K = 'h2'; it = 'Considerazioni aggiuntive e richieste di chiarimento'; en = 'Additional considerations and open questions' }
        @{ K = 'bullets'
           it = @('[[Identificazione di applicazioni e dati specifici]]', '[[Vincoli di rete e larghezza di banda]]', '[[Requisiti di conservazione a lungo termine e archiviazione]]')
           en = @('[[Identification of specific applications and data]]', '[[Network and bandwidth constraints]]', '[[Long-term retention and archiving requirements]]') }

        # ------------------------------------------------------------------ 11. Professional services
        @{ K = 'h1'; it = 'Servizi professionali'; en = 'Professional services' }
        @{ K = 'table'; W = @(28, 72)
           it = @(@('Figura', 'Attività'),
                  @('Project Manager', '[[Coordinamento, pianificazione, avanzamento]]'),
                  @('Solution Architect', '[[Design dell''architettura target]]'),
                  @('Consulente Senior', '[[Hardening, sicurezza, migrazioni]]'),
                  @('Consulente Expert', '[[Implementazione e configurazione]]'),
                  @('Consulente Junior', '[[Attività operative e documentazione]]'))
           en = @(@('Role', 'Activities'),
                  @('Project Manager', '[[Coordination, planning, tracking]]'),
                  @('Solution Architect', '[[Target architecture design]]'),
                  @('Senior Consultant', '[[Hardening, security, migrations]]'),
                  @('Expert Consultant', '[[Implementation and configuration]]'),
                  @('Junior Consultant', '[[Operational tasks and documentation]]')) }
        @{ K = 'h1'; it = 'Profilo aziendale'; en = 'Company profile' }
        @{ K = 'p'; it = '[[Profilo aziendale, certificazioni Veeam (es. VASP, VMCE) e mission del partner.]]'; en = '[[Company profile, Veeam certifications (e.g. VASP, VMCE) and mission of the partner.]]' }

        # ------------------------------------------------------------------ Appendices
        @{ K = 'h1'; NoNum = $true; it = 'Appendice A – Riferimenti Veeam'; en = 'Appendix A – Veeam references' }
        @{ K = 'refs' }
        @{ K = 'h1'; NoNum = $true; it = 'Appendice B – Controlli automatici'; en = 'Appendix B – Automated checks' }
        @{ K = 'p'
           it = 'Elenco dei controlli eseguiti dallo strumento VeeamVBRAssessment e del Veeam Security & Compliance Analyzer (codici SCA), con la sezione del documento in cui sono discussi.'
           en = 'List of the checks run by the VeeamVBRAssessment tool and by the Veeam Security & Compliance Analyzer (SCA codes), with the document section where each is discussed.' }
        @{ K = 'rulemap' }
        @{ K = 'h1'; NoNum = $true; it = 'Appendice C – Glossario'; en = 'Appendix C – Glossary' }
        @{ K = 'table'; W = @(22, 78)
           it = @(@('Termine', 'Definizione'),
                  @('RPO', 'Recovery Point Objective: perdita di dati massima accettabile, espressa in tempo.'),
                  @('RTO', 'Recovery Time Objective: tempo massimo accettabile per il ripristino del servizio.'),
                  @('3-2-1-1-0', '3 copie, 2 supporti, 1 offsite, 1 offline/immutabile, 0 errori di ripristino.'),
                  @('GFS', 'Grandfather-Father-Son: retention a lungo termine con punti settimanali, mensili e annuali.'),
                  @('SOBR', 'Scale-Out Backup Repository: repository logico composto da più extent e tier.'),
                  @('Hardened repository', 'Repository Linux con immutabilità a livello di file system (WORM).'),
                  @('VSA / VIA', 'Veeam Software Appliance / Veeam Infrastructure Appliance: appliance Linux hardened fornite da Veeam.'),
                  @('MFA', 'Multi-Factor Authentication: autenticazione a più fattori.'),
                  @('Four-Eyes Authorization', 'Approvazione da parte di un secondo amministratore delle operazioni sensibili.'),
                  @('KMS', 'Key Management Server: gestione centralizzata delle chiavi di cifratura (KMIP).'),
                  @('SureBackup', 'Verifica automatica della recuperabilità dei backup in un ambiente isolato.'))
           en = @(@('Term', 'Definition'),
                  @('RPO', 'Recovery Point Objective: maximum acceptable data loss, expressed in time.'),
                  @('RTO', 'Recovery Time Objective: maximum acceptable time to restore the service.'),
                  @('3-2-1-1-0', '3 copies, 2 media, 1 offsite, 1 offline/immutable, 0 recovery errors.'),
                  @('GFS', 'Grandfather-Father-Son: long-term retention with weekly, monthly and yearly points.'),
                  @('SOBR', 'Scale-Out Backup Repository: logical repository made of several extents and tiers.'),
                  @('Hardened repository', 'Linux repository with file-system level immutability (WORM).'),
                  @('VSA / VIA', 'Veeam Software Appliance / Veeam Infrastructure Appliance: hardened Linux appliances provided by Veeam.'),
                  @('MFA', 'Multi-Factor Authentication.'),
                  @('Four-eyes authorization', 'Approval of sensitive operations by a second administrator.'),
                  @('KMS', 'Key Management Server: centralised management of encryption keys (KMIP).'),
                  @('SureBackup', 'Automated verification of backup recoverability in an isolated environment.')) }
    )
}
