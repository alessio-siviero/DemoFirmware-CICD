# Setup manuale

Tutto ciò che è configurabile via API è automatizzato in
[scripts/setup-remote.sh](../scripts/setup-remote.sh) (richiede `gh auth login`
con permessi admin). Questo documento elenca **solo** ciò che richiede
intervento manuale, con la motivazione.

## 0. Prerequisito: eseguire lo script di setup remoto

```bash
gh auth login          # flusso OAuth interattivo: non automatizzabile
./scripts/setup-remote.sh
```

Lo script è idempotente: crea/aggiorna repo, branch `develop`, label,
repository variables, rulesets, Dependabot alerts/security updates e Private
Vulnerability Reporting.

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

## 4. Verifiche post-script nella UI

**Perché manuale:** alcune feature dipendono dal piano/visibilità della repo e
le API restituiscono errore silenzioso o 403 su piani non compatibili.

- Settings → Code security:
  - **Private vulnerability reporting** = Enabled (lo script lo abilita via
    API; verificare — disponibile solo su repo pubbliche);
  - **Secret scanning** + **Push protection** = Enabled (l'API
    `security_and_analysis` può richiedere GitHub Advanced Security su repo
    private; su repo pubbliche abilitare qui se lo script ha segnalato warning);
  - **Code scanning**: NON abilitare il "default setup" — questa repo usa la
    configurazione avanzata (`codeql.yml`); il default setup entrerebbe in
    conflitto.
- Settings → Rules → Rulesets: verificare che i 4 ruleset risultino `Active`.
  Nota: su repo **private** i ruleset richiedono piano Pro/Team/Enterprise;
  su repo pubbliche sono sempre disponibili (motivo per cui la repo è creata
  pubblica).
- Settings → General → Pull Requests: lo script imposta squash/merge e
  "Automatically delete head branches"; verificare che rifletta la policy.

## 5. DCO enforcement (opzionale)

**Perché manuale:** il check DCO nativo si ottiene installando la GitHub App
[DCO](https://github.com/apps/dco), operazione che richiede consenso
interattivo dell'owner dell'account/org.

In alternativa il sign-off è già richiesto dal template di PR (checklist) e
da CONTRIBUTING.md.

## 6. Reporting CRA (organizzativo, fuori da GitHub)

Registrare il PSIRT sulla piattaforma unica di reporting ENISA/CSIRT nazionale
e mappare i contatti in `docs/VULN-HANDLING.md`. Nessuna API GitHub coinvolta.
