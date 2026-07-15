# Secrets e repository variables

Regola generale: **nessun secret hardcoded** nel sorgente o nei workflow. I
workflow usano esclusivamente `secrets.*` e `vars.*`. Il `GITHUB_TOKEN`
automatico (con `permissions:` minimali dichiarate per job) copre tutte le
operazioni verso GitHub: non servono PAT.

## GitHub Secrets attesi

| Nome | Scopo | Usato da | Chi lo popola | Note |
|---|---|---|---|---|
| `GPG_PRIVATE_KEY` | Chiave privata GPG (ASCII-armored) per firmare gli artefatti di release | `release.yml` (solo se `SIGNING_METHOD=gpg`) | Release manager / team security | Esportare con `gpg --armor --export-secret-keys <keyid>`. Chiave dedicata alla firma release, non personale |
| `GPG_PASSPHRASE` | Passphrase della chiave di cui sopra | `release.yml` (solo se `SIGNING_METHOD=gpg`) | Release manager / team security | — |
| `SECURITY_TRIAGE_TOKEN` | Fine-grained PAT per leggere gli alert Dependabot e le security advisory (il `GITHUB_TOKEN` dei workflow non ha queste permission) | `security-issues.yml` | Maintainer/PSIRT | Fine-grained PAT limitato a questa repo, permission: **Dependabot alerts: Read**, **Security advisories: Read** (+ Metadata). Scadenza max 1 anno: ruotarlo. Senza il token, il workflow salta quelle sorgenti con warning |

Con il metodo di firma di default (**cosign keyless**, via Sigstore/OIDC) non
serve **alcun** secret: l'identità è il workflow stesso (`id-token: write`).

Se in futuro la build Yocto dovesse accedere a mirror privati (sstate,
downloads) o registry, i relativi token vanno aggiunti qui e censiti in questa
tabella prima dell'uso.

## Repository variables attese

| Nome | Default | Scopo |
|---|---|---|
| `YOCTO_RUNNER_LABEL` | `yocto-builder` | Label del runner self-hosted che esegue le build BitBake |
| `YOCTO_IMAGE` | `demofirmware-image` | Immagine target passata a `bitbake` |
| `SIGNING_METHOD` | `cosign` | Metodo di firma degli artefatti di release: `cosign` (keyless) o `gpg`. Nota per repo private: cosign keyless registra nel log di trasparenza **pubblico** Rekor il nome della repo e il digest degli artefatti; se questo metadato è un problema, usare `gpg` |
| `CODEQL_ENABLED` | `false` su repo privata, `true` su pubblica | Gate del workflow `codeql`: su repo privata richiede l'add-on GitHub Code Security (org Team/Enterprise) |
| `ATTESTATIONS_ENABLED` | `false` su repo privata, `true` su pubblica | Gate dello step di attestazione provenienza in `release.yml`: su repo privata richiede GitHub Enterprise Cloud |

Le variables sono create da [scripts/setup-remote.sh](../scripts/setup-remote.sh);
i secrets vanno popolati manualmente (Settings → Secrets and variables →
Actions) o con:

```bash
gh secret set GPG_PRIVATE_KEY < release-signing-key.asc
gh secret set GPG_PASSPHRASE
```

## Regole di igiene

- Mai stampare secret nei log (`set -x` vietato nei blocchi che li usano).
- Rotazione: chiave di firma GPG ruotata almeno ogni 2 anni o in caso di
  sospetta compromissione (in tal caso: revoca, re-firma degli artefatti
  supportati, advisory).
- Secret scanning e push protection sono abilitati sulla repo (vedi
  [SETUP-MANUALE.md](SETUP-MANUALE.md) se il piano non lo consente via API).
