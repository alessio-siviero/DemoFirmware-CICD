# Naming convention delle versioni

## Formato

SemVer esteso per firmware:

```text
vMAJOR.MINOR.PATCH[+<hw-rev>.<build>]
```

- **Tag Git firmato** (`git tag -s`), creato su `main` (release nuove) o su
  `release/vX.Y` (manutenzione di linee precedenti).
- I metadata di build dopo `+` sono **opzionali** e non influenzano la
  precedenza tra versioni (SemVer 2.0 §10). Servono a legare l'artefatto alla
  revisione hardware e al numero di build della toolchain.

Esempi validi:

```text
v1.0.0
v2.1.0+hw3.b214
v2.1.1+hw3.b219
```

Regex di validazione (applicata dal workflow `release`, che fallisce se il tag
non è conforme):

```text
^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(\+[0-9A-Za-z]+(\.[0-9A-Za-z]+)*)?$
```

## Cosa incrementa cosa

| Incremento | Quando | Esempi |
|---|---|---|
| **MAJOR** | Modifiche incompatibili: rottura dell'API/ABI verso applicazioni o accessori, cambio formato dati persistenti senza migrazione, modifica del meccanismo di update che impedisce l'aggiornamento diretto da versioni precedenti, rimozione di funzionalità | `v1.4.2 → v2.0.0` |
| **MINOR** | Nuove funzionalità retro-compatibili, nuovo hardware supportato, deprecazioni (senza rimozione) | `v2.0.0 → v2.1.0` |
| **PATCH** | Bug fix e **security fix** retro-compatibili. Ogni security update è almeno un PATCH e riporta gli advisory/CVE risolti nelle release note | `v2.1.0 → v2.1.1` |

Convenzioni collegate:

- I commit seguono Conventional Commits (vedi [CONTRIBUTING.md](../CONTRIBUTING.md)):
  `feat` → MINOR, `fix` → PATCH, `!`/`BREAKING CHANGE` → MAJOR. Questo rende
  l'incremento di versione derivabile dalla storia dei commit.
- Il branch di stabilizzazione si chiama `release/vMAJOR.MINOR` (senza PATCH):
  da esso vengono taggati `vX.Y.0` e i successivi `vX.Y.Z` di manutenzione.
- Gli hotfix usano il branch `hotfix/vX.Y.Z` con la versione **di arrivo**.

## Periodo di supporto

Ogni release dichiara nelle note (sezione "Supported until", obbligatoria nel
[template](../.github/RELEASE_TEMPLATE.md)) fino a quando la linea riceverà
security update. Il periodo di supporto è un'informazione richiesta dal CRA
(art. 13(8) e Annex II): per i prodotti in produzione il default aziendale è
**5 anni dalla prima release della linea**, salvo diversa indicazione.

## Ciclo di vita di una versione

1. Feature freeze: si apre `release/vX.Y` da `develop`.
2. Stabilizzazione: solo `fix` su `release/vX.Y`.
3. Release: merge su `main`, tag firmato `vX.Y.0` → build completa, SBOM,
   firma artefatti, bozza di release (workflow `release`).
4. Manutenzione: fix di sicurezza taggati `vX.Y.Z` sulla linea finché
   supportata; la stessa correzione viene portata anche su `develop`/`main`.
