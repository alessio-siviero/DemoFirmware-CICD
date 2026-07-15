# Processo interno di gestione delle vulnerabilità

Processo conforme a CRA Annex I Parte II e IEC 62443-4-1 (practice DM —
*Management of security-related issues*, SUM — *Security update management*).
La policy pubblica verso i ricercatori è in [SECURITY.md](../SECURITY.md).

## Canali di intake

| Canale | Sorgente | Automazione |
|---|---|---|
| PSIRT aziendale (<psirt@mooves.it>) | ricercatori esterni, clienti, partner, CSIRT | triage manuale, apertura issue `security` |
| GitHub Private Vulnerability Reporting *(solo quando la repo è pubblica)* | ricercatori esterni | advisory privato in Security → Advisories, issue automatica via `security-issues` |
| Dependabot alerts | dipendenze (GitHub Actions, submodule) | alert + PR automatiche di aggiornamento, issue automatica via `security-issues` |
| Workflow `vuln-scan` (settimanale) | scansione Grype dell'ultima SBOM pubblicata | issue automatica con label `security` per severity ≥ HIGH |
| CodeQL | codice C/C++ della repo | alert in Security → Code scanning, issue automatica via `security-issues` |

Il workflow **`security-issues`** (giornaliero + on-demand) converte ogni
alert nativo GitHub (Dependabot, code scanning, advisory/PVR) in una issue
con label `security` e `priority/*` derivata dalla severity, deduplicata: la
coda di triage è quindi unica, la lista delle issue aperte con label
`security`. Richiede il secret `SECURITY_TRIAGE_TOKEN` (vedi
[SECRETS.md](SECRETS.md)) per le sorgenti non leggibili dal `GITHUB_TOKEN`.

## Flusso

```mermaid
flowchart LR
  A[Intake] --> B[Triage ≤ 2 gg lavorativi]
  B --> C[Valutazione impatto CVSS]
  C --> D[Fix su hotfix/vX.Y.Z]
  D --> E[Security release PATCH]
  E --> F[Advisory + notifica]
```

### 1. Triage (≤ 2 giorni lavorativi dall'intake)

- Deduplica rispetto a issue/advisory esistenti.
- Conferma dell'applicabilità (componente presente nella SBOM? versione
  supportata?). I falsi positivi si chiudono motivando nella issue.
- Assegnazione owner e label `priority/*`; ack al segnalatore entro 5 giorni
  lavorativi (impegno in SECURITY.md).

### 2. Valutazione impatto

- Scoring **CVSS v3.1** nel contesto del prodotto (vettore di attacco reale
  sulla board, non solo il punteggio NVD).
- Verifica di **sfruttamento attivo** (KEV, threat intel): se sì, scattano gli
  obblighi di reporting CRA (vedi sotto).
- Identificazione delle linee `release/vX.Y` supportate impattate.

### 3. Fix

- Branch `hotfix/vX.Y.Z` da `main` (o dalla `release/vX.Y` interessata).
- PR con review obbligatoria; il fix include ove possibile un test di
  regressione.
- Backport su tutte le linee supportate impattate e su `develop`.

### 4. Security release

- Tag firmato `vX.Y.Z` (PATCH) per ogni linea impattata → il workflow
  `release` produce build, SBOM aggiornata, checksum, firma e attestazione di
  provenienza.
- Le release note compilano la sezione **Security fixes** con CVE/advisory ID
  e CVSS. Gli update di sicurezza sono gratuiti e distribuiti senza ritardo
  (CRA Annex I Parte II, punti 2, 7 e 8).

### 5. Notifica e disclosure

- Pubblicazione dell'advisory con credit al segnalatore. Nota: i **GitHub
  Security Advisories** pubblici richiedono una repo pubblica; finché la repo
  è privata l'advisory va pubblicato sul canale di prodotto (portale clienti,
  sito) e il CVE va richiesto tramite una CNA (es. MITRE).
- Comunicazione agli utenti tramite le release note e i canali di prodotto.
- Disclosure coordinata con il segnalatore (default: entro 90 giorni).

## Target di remediation (SLA interni)

| Severity (CVSS v3.1) | Fix disponibile entro |
|---|---|
| Critical (9.0–10.0) | 7 giorni di calendario |
| High (7.0–8.9) | 30 giorni |
| Medium (4.0–6.9) | 90 giorni |
| Low (0.1–3.9) | best effort, prossima release ordinaria |

Vulnerabilità **attivamente sfruttate**: fix o mitigazione senza ritardo,
indipendentemente dalla severity.

## Obblighi di reporting CRA (art. 14)

Per **vulnerabilità attivamente sfruttate** e **incidenti gravi** con impatto
sulla sicurezza del prodotto, il fabbricante notifica tramite la piattaforma
unica di reporting (ENISA / CSIRT di coordinamento nazionale):

| Scadenza | Contenuto |
|---|---|
| **≤ 24 h** dalla conoscenza | Early warning |
| **≤ 72 h** | Notifica con dettagli su natura, severity, mitigazioni disponibili |
| **≤ 14 giorni** (vulnerabilità) / **≤ 1 mese** (incidenti) | Report finale |

Responsabile: PSIRT aziendale. Il triage (fase 1) deve quindi stabilire
*subito* se esiste evidenza di sfruttamento attivo, perché fa partire il
countdown delle 24 ore. Gli utenti impattati vanno informati senza ritardo
ingiustificato, incluse le misure correttive o mitigazioni applicabili.

## Ruoli

| Ruolo | Responsabilità |
|---|---|
| PSIRT | intake, coordinamento disclosure, reporting ENISA/CSIRT |
| Maintainer firmware (CODEOWNERS) | triage tecnico, fix, backport |
| Release manager | security release, verifica SBOM/firme |
