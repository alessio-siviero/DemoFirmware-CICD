# Contribuire a DemoFirmware-CICD

Grazie per il contributo! Questa guida riassume le regole operative; il
branching model completo è nel [README](README.md).

## Flusso di lavoro

1. **Apri (o fatti assegnare) una issue** usando i template in
   `.github/ISSUE_TEMPLATE/`. Niente lavoro senza issue tracciata.
2. All'assegnazione della issue (o commentando `/branch`) viene creato
   automaticamente il branch `feature/<numero>-<slug>` da `develop`.
3. Sviluppa sul feature branch e apri una **PR verso `develop`** compilando il
   template. Le PR verso `main` sono riservate a `release/*` e `hotfix/*`.
4. La PR richiede: 1 review approvata, status check `lint` (e `build` per
   `main`/`release/*`) verdi, thread di review risolti.

## Requisiti sui commit

Tutti e tre i requisiti sono **obbligatori** e verificati (ruleset + CI):

### 1. Commit firmati

I ruleset richiedono firme verificate (GPG o SSH) su `main`, `develop` e
`release/*`. Configurazione una tantum:

```bash
# firma SSH (consigliata)
git config --global gpg.format ssh
git config --global user.signingkey ~/.ssh/id_ed25519.pub
git config --global commit.gpgsign true
```

Registra poi la chiave come *signing key* nel tuo profilo GitHub
(Settings → SSH and GPG keys).

### 2. Conventional Commits

Formato del messaggio: `<tipo>(<scope opzionale>): <descrizione>`

| Tipo | Uso | Effetto sulla versione |
|---|---|---|
| `feat` | nuova funzionalità | MINOR |
| `fix` | bug fix o security fix | PATCH |
| `feat!` / `fix!` / `BREAKING CHANGE:` | modifica incompatibile | MAJOR |
| `docs`, `style`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, `revert` | manutenzione | — |

Esempi:

```text
feat(telemetry): add MQTT heartbeat publisher
fix(ota): validate image signature before flashing
ci: pin actions to commit SHA
```

Il check `commitlint` nel workflow `lint` fallisce la PR se un commit non è
conforme.

### 3. DCO (Developer Certificate of Origin)

Ogni commit deve includere il sign-off (`git commit -s`), che aggiunge:

```text
Signed-off-by: Nome Cognome <email@example.com>
```

Con il sign-off dichiari di avere il diritto di contribuire il codice secondo
il [DCO 1.1](https://developercertificate.org/).

## Qualità del codice

Prima di aprire la PR, esegui in locale gli stessi check del workflow `lint`:

```bash
# C/C++
cppcheck --enable=warning,style,performance,portability --error-exitcode=1 --inline-suppr src/
clang-format --dry-run -Werror src/*.c src/*.h

# script shell
shellcheck --severity=warning scripts/*.sh

# workflow
yamllint --strict .github/workflows/ .github/dependabot.yml
```

## Sicurezza

- Non committare **mai** secret, chiavi o credenziali (vedi
  [docs/SECRETS.md](docs/SECRETS.md)).
- Se il tuo contributo tocca superfici di sicurezza (parsing input, crypto,
  OTA, rete), segnalalo nella sezione "Security impact" del template di PR.
- Le vulnerabilità non pubbliche si segnalano solo tramite il canale privato
  descritto in [SECURITY.md](SECURITY.md).
