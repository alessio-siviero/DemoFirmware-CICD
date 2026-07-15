# DemoFirmware-CICD

[![lint](https://github.com/alessio-siviero/DemoFirmware-CICD/actions/workflows/lint.yml/badge.svg)](https://github.com/alessio-siviero/DemoFirmware-CICD/actions/workflows/lint.yml)
[![build](https://github.com/alessio-siviero/DemoFirmware-CICD/actions/workflows/build.yml/badge.svg)](https://github.com/alessio-siviero/DemoFirmware-CICD/actions/workflows/build.yml)
[![codeql](https://github.com/alessio-siviero/DemoFirmware-CICD/actions/workflows/codeql.yml/badge.svg)](https://github.com/alessio-siviero/DemoFirmware-CICD/actions/workflows/codeql.yml)
[![vuln-scan](https://github.com/alessio-siviero/DemoFirmware-CICD/actions/workflows/vuln-scan.yml/badge.svg)](https://github.com/alessio-siviero/DemoFirmware-CICD/actions/workflows/vuln-scan.yml)

Repository di riferimento per la gestione del ciclo di vita del sorgente di un
firmware per board Linux embedded, con build esterna basata su **Yocto/BitBake**.

La repository è progettata per soddisfare i requisiti del **Cyber Resilience Act**
(Reg. UE 2024/2847) — in particolare Annex I Parte I (sicurezza del prodotto) e
Parte II (gestione delle vulnerabilità) — con coerenza metodologica rispetto a
**IEC 62443-4-1** (Secure Development Lifecycle). La mappatura completa
requisito → evidenza è in [docs/CRA-MAPPING.md](docs/CRA-MAPPING.md).

## Branching model

Il modello è pensato per firmware con **release manutenute in parallelo**: ogni
linea `release/vX.Y` riceve fix (in particolare fix di sicurezza) per tutto il
periodo di supporto dichiarato nelle release note.

| Branch | Origine | Scopo | Regole |
|---|---|---|---|
| `main` | — | Mainstream, **sempre rilasciabile**. Ogni release è un tag firmato su `main` (o su `release/vX.Y` per le linee manutenute). | Protetto: PR obbligatoria + 1 review, status check `lint`+`build`, commit firmati, linear history, no force-push/delete |
| `develop` | `main` | Integrazione continua delle feature | Protetto: PR obbligatoria + 1 review, status check `lint`, commit firmati |
| `feature/<issue-id>-<slug>` | `develop` | Sviluppo di una singola issue (creato automaticamente dal workflow `issue-branch`) | Naming enforced (ruleset + check CI) |
| `release/vX.Y` | `develop` | Stabilizzazione di una minor release; solo fix, no feature | Protetto come `main` (senza linear history) |
| `hotfix/vX.Y.Z` | `main` (o `release/vX.Y`) | Fix urgenti / security fix su versioni rilasciate | Naming enforced; merge back su `main` **e** `develop` |

### Flusso

```mermaid
gitGraph
  commit id: "init"
  commit id: "release 1.0" tag: "v1.0.0"
  branch develop
  commit id: "integrazione"
  branch feature/42-telemetria
  commit id: "feat: telemetria"
  checkout develop
  merge feature/42-telemetria
  branch release/v1.1
  commit id: "fix: stabilizzazione"
  checkout main
  merge release/v1.1 tag: "v1.1.0"
  checkout develop
  merge release/v1.1
  checkout main
  branch hotfix/v1.1.1
  commit id: "fix: CVE-2026-XXXX"
  checkout main
  merge hotfix/v1.1.1 tag: "v1.1.1"
  checkout develop
  merge hotfix/v1.1.1
```

Regole operative:

1. Ogni attività parte da una **issue**. All'assegnazione (o con il commento
   `/branch`) viene creato automaticamente `feature/<numero>-<slug>` da `develop`.
2. Le feature rientrano in `develop` via PR (review + `lint` verdi, commit
   firmati e Conventional Commits — vedi [CONTRIBUTING.md](CONTRIBUTING.md)).
3. A feature-freeze si apre `release/vX.Y` da `develop`: solo stabilizzazione.
4. La release si chiude con merge su `main` e **tag firmato** `vX.Y.0`
   (convenzione in [docs/VERSIONING.md](docs/VERSIONING.md)); il tag fa partire
   la build di release e la bozza di release su GitHub.
5. I fix di sicurezza su versioni rilasciate passano da `hotfix/vX.Y.Z`
   (processo in [docs/VULN-HANDLING.md](docs/VULN-HANDLING.md)).

Il modello è **vincolante**: è applicato tramite GitHub Rulesets (protezione di
`main`/`develop`/`release/*`, firma dei commit, status check obbligatori,
naming dei branch) più il workflow `branch-name-check` per i casi non coperti
dai ruleset. Configurazione: [scripts/setup-remote.sh](scripts/setup-remote.sh).

## Build

La build Yocto **non** gira sui runner GitHub-hosted: i workflow fanno dispatch
verso un runner self-hosted con label `yocto-builder` (parametrica via repository
variable `YOCTO_RUNNER_LABEL`), già provisionato con poky e i layer necessari
(vedi [docs/SETUP-MANUALE.md](docs/SETUP-MANUALE.md)).

- **PR verso `main`/`release/*`** → build di verifica (`bitbake --dry-run`) dell'immagine `YOCTO_IMAGE`.
- **Tag `v*`** → build completa di release: immagine firmware, manifest licenze e **SBOM SPDX** (classe Yocto `create-spdx` — requisito CRA, Annex I Parte II punto 1).

## Release

Il push di un tag firmato `vX.Y.Z` (validato contro la naming convention)
produce una **release in bozza** con: binario firmware, `SHA256SUMS`, firma del
binario (cosign keyless o GPG, parametrico via variable `SIGNING_METHOD`),
SBOM e attestazione di provenienza (`actions/attest-build-provenance`).
Template note di release: [.github/RELEASE_TEMPLATE.md](.github/RELEASE_TEMPLATE.md).

## Quickstart

```bash
git clone https://github.com/alessio-siviero/DemoFirmware-CICD.git
cd DemoFirmware-CICD

# build locale dell'app demo (per lint/CodeQL)
make -C src && ./src/demofirmware --version

# configurazione remota completa (rulesets, label, variables, security, ...)
gh auth login
./scripts/setup-remote.sh          # repo privata (default); "public" per pubblica
```

## Struttura

| Percorso | Contenuto |
|---|---|
| `.github/workflows/` | lint, build, release, issue-branch, vuln-scan, security-issues, codeql, branch-name-check |
| `docs/` | [VERSIONING](docs/VERSIONING.md) · [VULN-HANDLING](docs/VULN-HANDLING.md) · [SECRETS](docs/SECRETS.md) · [SETUP-MANUALE](docs/SETUP-MANUALE.md) · [CRA-MAPPING](docs/CRA-MAPPING.md) |
| `src/` | Sorgente demo C con Makefile (esercita lint e CodeQL) |
| `meta-demofirmware/` | Scheletro layer Yocto (layer.conf, recipe applicazione, recipe immagine) |
| [SECURITY.md](SECURITY.md) | Coordinated Vulnerability Disclosure policy |

## Sicurezza

Le vulnerabilità **non pubbliche** vanno segnalate esclusivamente al PSIRT
aziendale (<psirt@mooves.it>); su repo pubblica è disponibile anche GitHub
Private Vulnerability Reporting. Policy completa: [SECURITY.md](SECURITY.md).

Ogni segnalazione nativa GitHub (alert Dependabot, alert CodeQL, advisory/PVR)
genera automaticamente una issue con label `security` tramite il workflow
`security-issues` (giornaliero), che alimenta il processo di triage di
[docs/VULN-HANDLING.md](docs/VULN-HANDLING.md).
