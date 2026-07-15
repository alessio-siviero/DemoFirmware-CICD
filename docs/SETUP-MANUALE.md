# Setup manuale

Tutto ciò che è configurabile via API è automatizzato in
[scripts/setup-remote.sh](../scripts/setup-remote.sh) (richiede `gh auth login`
con permessi admin). Questo documento elenca **solo** ciò che richiede
intervento manuale, con la motivazione.

## 0. Prerequisito: eseguire lo script di setup remoto

```bash
gh auth login                      # flusso OAuth interattivo: non automatizzabile
./scripts/setup-remote.sh          # default: repo PRIVATA
# oppure, per crearla pubblica:
./scripts/setup-remote.sh public
# owner diverso dall'utente autenticato (es. organizzazione):
GH_OWNER=mia-org ./scripts/setup-remote.sh private
```

La visibilità è un **parametro** (`private` default, oppure `public`) così da
poter scegliere di volta in volta. Vale per la *creazione*: se la repo esiste
già con una visibilità diversa, lo script **non** la cambia in automatico
(operazione sensibile e in parte irreversibile) — avvisa e prosegue usando la
visibilità reale, indicando il comando `gh repo edit` per cambiarla a mano.

Lo script è idempotente: crea/aggiorna la repo, branch `develop`, label,
repository variables, rulesets e Dependabot alerts/security updates. Le
feature legate a visibilità/piano (PVR, secret scanning, CodeQL, attestations)
sono gestite con toggle e messaggi espliciti — vedi §4.

## 1. Runner self-hosted `yocto-builder`

**Perché manuale:** la registrazione del runner richiede l'esecuzione
dell'agent sulla macchina di build; il provisioning Yocto è infrastruttura
esterna a GitHub.

1. Settings → Actions → Runners → *New self-hosted runner* (Linux x64) ed
   eseguire i comandi indicati sulla macchina di build.
2. Assegnare le label: `self-hosted`, `linux`, `yocto-builder` (o il valore
   scelto per la variable `YOCTO_RUNNER_LABEL`).
3. Provisioning della macchina:
   - clone di poky (branch LTS, es. `scarthgap`) e dei layer richiesti;
   - variabili d'ambiente **di macchina** per il servizio runner:
     `POKY_DIR=/opt/yocto/poky`, `BUILDDIR_BASE=/opt/yocto/build`
     (usate da `build.yml`);
   - in `conf/local.conf` del build dir persistente:

     ```text
     INHERIT += "create-spdx"
     SPDX_PRETTY = "1"
     ```

     (obbligatorio: la SBOM SPDX è un deliverable CRA, `build.yml` fallisce
     se assente nella build di release).
4. **Sicurezza del runner** — Settings → Actions → General:
   - "Require approval for all external contributors" (o "for first-time
     contributors"): evita che PR da fork eseguano codice sul runner
     self-hosted;
   - valutare un runner group dedicato se si passa a organizzazione.

## 2. Firma dei commit da parte degli sviluppatori

**Perché manuale:** le chiavi appartengono alle persone; GitHub non espone API
per configurare i client degli sviluppatori.

Ogni contributor deve configurare la firma (SSH o GPG) e registrare la chiave
nel proprio profilo GitHub come **signing key**, altrimenti il ruleset
`required_signatures` rifiuterà i push. Istruzioni in
[CONTRIBUTING.md](../CONTRIBUTING.md).

## 3. Chiave di firma release (solo se `SIGNING_METHOD=gpg`)

**Perché manuale:** i secret non devono transitare da script versionati.

Popolare `GPG_PRIVATE_KEY` e `GPG_PASSPHRASE` come da
[SECRETS.md](SECRETS.md). Con il default `cosign` (keyless) non serve nulla.

## 4. Piano GitHub e feature disponibili su repo PRIVATA

**Perché manuale:** l'upgrade di piano e l'acquisto di add-on si fanno solo
dalla UI/billing; alcune feature non esistono proprio su repo private.

La repo è creata **privata** (requisito aziendale). Matrice di ciò che serve:

| Feature | Disponibile su privata? | Requisito |
|---|---|---|
| Rulesets (protezione branch, firme, status check) | ✅ | **GitHub Pro** (account personale) o **Team** (org). Con Free i ruleset non sono applicabili: lo script fallisce con messaggio esplicito |
| CODEOWNERS enforcement | ✅ | Pro / Team |
| Dependabot alerts + security updates | ✅ | incluso in tutti i piani |
| Issue forms, label, Projects, Milestones | ✅ | inclusi in tutti i piani |
| Actions su runner GitHub-hosted | ✅ | consumano il monte minuti (Free 2000/mese, Pro 3000; il runner self-hosted `yocto-builder` è illimitato) |
| Code scanning / CodeQL | ⚠️ | add-on **GitHub Code Security**, acquistabile solo da **organizzazioni** su piano Team/Enterprise. NON disponibile per account personali, a nessun prezzo. Gate: variable `CODEQL_ENABLED` |
| Secret scanning + push protection | ⚠️ | add-on **GitHub Secret Protection**, stesso vincolo (solo org Team/Enterprise) |
| Artifact attestations (`attest-build-provenance`) | ⚠️ | **GitHub Enterprise Cloud**. Gate: variable `ATTESTATIONS_ENABLED`; l'integrità resta coperta da SHA256SUMS + firma cosign/GPG |
| **Private Vulnerability Reporting** | ❌ | esiste **solo su repo pubbliche**, a qualunque piano. Canale CVD sostitutivo: PSIRT email (SECURITY.md) |
| Repository security advisories (GHSA pubblici) | ❌ | solo repo pubbliche. Gli advisory di prodotto vanno pubblicati su altro canale (sito, portale clienti) |

Verifiche nella UI dopo lo script:

- Settings → Rules → Rulesets: i 4 ruleset devono risultare `Active`.
- Settings → Code security: **Code scanning "default setup" NON va abilitato**
  (questa repo usa la configurazione avanzata `codeql.yml`, quando l'add-on
  sarà attivo); se si acquista Secret Protection, abilitare secret scanning +
  push protection qui qualora lo script avesse segnalato WARN.
- Settings → General → Pull Requests: lo script imposta squash/merge e
  "Automatically delete head branches"; verificare che rifletta la policy.
- Nota privacy sulla firma release: il default `cosign` keyless scrive nel log
  di trasparenza pubblico (Rekor) nome repo e digest artefatti. Se non è
  accettabile per una repo privata, impostare `SIGNING_METHOD=gpg` e popolare
  i secret GPG (SECRETS.md).

## 4-bis. Token per il workflow `security-issues`

**Perché manuale:** i PAT si creano solo dalla UI e non devono transitare da
script versionati.

Il workflow `security-issues.yml` (apertura automatica di issue `security` da
alert Dependabot/CodeQL/advisory) legge gli alert Dependabot e le advisory con
un fine-grained PAT, perché il `GITHUB_TOKEN` dei workflow non ha quelle
permission:

1. Settings profilo → Developer settings → Fine-grained tokens → Generate new
   token; Repository access: **solo questa repo**; permissions: *Dependabot
   alerts: Read*, *Security advisories: Read* (Metadata: Read è implicito).
2. `gh secret set SECURITY_TRIAGE_TOKEN` (o UI → Actions secrets).
3. Annotare la scadenza e ruotarlo (max 1 anno).

Senza il token il workflow continua a funzionare per gli alert CodeQL e salta
le altre sorgenti con un warning nel log.

## 5. DCO enforcement (opzionale)

**Perché manuale:** il check DCO nativo si ottiene installando la GitHub App
[DCO](https://github.com/apps/dco), operazione che richiede consenso
interattivo dell'owner dell'account/org.

In alternativa il sign-off è già richiesto dal template di PR (checklist) e
da CONTRIBUTING.md.

## 6. Reporting CRA (organizzativo, fuori da GitHub)

Registrare il PSIRT sulla piattaforma unica di reporting ENISA/CSIRT nazionale
e mappare i contatti in `docs/VULN-HANDLING.md`. Nessuna API GitHub coinvolta.
