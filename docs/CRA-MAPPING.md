# Mappatura CRA → evidenze nella repository

Tabella di corrispondenza tra i requisiti rilevanti del **Cyber Resilience
Act** (Reg. UE 2024/2847) e gli elementi concreti di questa repository.
Documento pensato come evidenza per la documentazione tecnica di conformità
(Annex VII) limitatamente alla parte di *source lifecycle management*: la
conformità di prodotto richiede anche evidenze fuori dallo scope di questa
repo (risk assessment, hardening del device, meccanismo OTA on-device, ecc.).

## Annex I, Parte I — Requisiti di sicurezza del prodotto

| Requisito | Copertura in questa repo | Evidenza |
|---|---|---|
| Punto 1 — prodotto senza vulnerabilità note sfruttabili al rilascio | Scansione SBOM pre/post release, alert dipendenze, analisi statica | `.github/workflows/vuln-scan.yml`, `.github/dependabot.yml`, `.github/workflows/codeql.yml` |
| Punto 2(b) — vulnerabilità gestibili tramite security update | Linee `release/vX.Y` manutenute, hotfix flow, security release PATCH | README (branching model), `docs/VERSIONING.md`, `docs/VULN-HANDLING.md` |
| Punto 2(e)/(f) — integrità di programmi e configurazione | Integrità del sorgente: commit e tag firmati obbligatori, linear history, no force-push. Integrità degli artefatti: checksum, firma (cosign/GPG), attestazione di provenienza SLSA | Rulesets (`scripts/setup-remote.sh`), `.github/workflows/release.yml` |
| Punto 2(i) — riduzione superficie di attacco | Immagine con `read-only-rootfs`; CI con `permissions:` minimali e action pinnate a SHA (supply chain) | `meta-demofirmware/recipes-core/images/demofirmware-image.bb`, tutti i workflow |

## Annex I, Parte II — Gestione delle vulnerabilità

| Requisito | Copertura in questa repo | Evidenza |
|---|---|---|
| Punto 1 — identificare e documentare vulnerabilità e componenti, **SBOM** in formato machine-readable | SBOM SPDX generata da Yocto (`create-spdx`) a ogni build di release e allegata alla release; manifest licenze; ogni alert (Dependabot/CodeQL/advisory) documentato automaticamente come issue `security` | `.github/workflows/build.yml`, `.github/workflows/release.yml`, `.github/workflows/security-issues.yml`, recipe immagine |
| Punto 2 — remediation **senza ritardo**, security update gratuiti | SLA di remediation per severity, hotfix flow, release PATCH firmate distribuite via GitHub Releases | `docs/VULN-HANDLING.md` §SLA, `.github/workflows/release.yml` |
| Punto 3 — test e review regolari | CodeQL schedulato, vuln-scan settimanale della SBOM, lint su ogni PR, review obbligatoria | `.github/workflows/codeql.yml`, `vuln-scan.yml`, `lint.yml`, rulesets |
| Punto 4 — disclosure pubblica delle vulnerabilità corrette | Sezione "Security fixes" obbligatoria nelle release note + advisory sul canale di prodotto (i GHSA GitHub richiedono repo pubblica) | `docs/VULN-HANDLING.md` §5, `.github/RELEASE_TEMPLATE.md` |
| Punto 5 — **policy di Coordinated Vulnerability Disclosure** | CVD policy con canale privato (PSIRT email; PVR in aggiunta quando la repo è pubblica), tempi di risposta, safe harbor | `SECURITY.md` |
| Punto 6 — facilitare le segnalazioni, indirizzo di contatto | Contatto PSIRT pubblicato; template issue dedicato per vulnerabilità già pubbliche; intake automatizzato in issue `security` | `SECURITY.md`, `.github/ISSUE_TEMPLATE/security_vulnerability.yml`, `.github/workflows/security-issues.yml` |
| Punto 7 — **distribuzione sicura degli update** | Artefatti con SHA256SUMS, firma cosign keyless/GPG, attestazione `attest-build-provenance`, tag firmati e `--verify-tag` | `.github/workflows/release.yml` |
| Punto 8 — patch diffuse senza ritardo, gratuite, con advisory | Processo di security release + advisory; release note con upgrade notes | `docs/VULN-HANDLING.md`, `.github/RELEASE_TEMPLATE.md` |

## Altri articoli rilevanti

| Requisito | Copertura | Evidenza |
|---|---|---|
| Art. 13(8) / Annex II — periodo di supporto dichiarato all'utente | Sezione obbligatoria **"Supported until"** in ogni release; default 5 anni | `.github/RELEASE_TEMPLATE.md`, `docs/VERSIONING.md` |
| Art. 14 — reporting vulnerabilità attivamente sfruttate (early warning 24h, notifica 72h, report 14gg) | Processo interno con trigger nel triage e responsabilità PSIRT | `docs/VULN-HANDLING.md` §Obblighi di reporting |

## Coerenza con IEC 62443-4-1 (framework di processo)

| Practice 62443-4-1 | Elemento della repo |
|---|---|
| SM — Security management | Governance: CODEOWNERS, rulesets, CONTRIBUTING, permessi minimali in CI |
| SI — Secure implementation | Lint (cppcheck, clang-format, shellcheck), Conventional Commits, review obbligatoria |
| SVV — Security verification & validation | CodeQL, vuln-scan schedulato, status check obbligatori |
| DM — Management of security-related issues | `SECURITY.md` (CVD), `docs/VULN-HANDLING.md` (triage → fix → notifica) |
| SUM — Security update management | Hotfix flow, security release firmate, `docs/VERSIONING.md` |
| SG — Security guidelines | Release note con upgrade notes; documentazione in `docs/` |
