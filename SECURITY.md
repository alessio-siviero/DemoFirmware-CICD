# Security Policy

This document describes the Coordinated Vulnerability Disclosure (CVD) policy
for the DemoFirmware product, in line with the EU Cyber Resilience Act
(Regulation (EU) 2024/2847, Annex I Part II) and IEC 62443-4-1 (practice DM,
Management of security-related issues).

## Supported versions

Security updates are provided for the release lines listed below, until the
"supported until" date published in each release's notes.

| Version line | Supported |
| --- | --- |
| Latest release on `main` | ✅ |
| Maintained `release/vX.Y` lines | ✅ (see release notes for end-of-support date) |
| Older versions | ❌ |

## Reporting a vulnerability

**Please do NOT open a public issue for undisclosed vulnerabilities.**

Preferred channel:

- **Corporate PSIRT**: <psirt@mooves.it> — please encrypt sensitive reports if
  possible and include "DemoFirmware" in the subject line.

Additional channel, available only while this repository is public (GitHub
does not offer it on private repositories):

- **GitHub Private Vulnerability Reporting**:
  <https://github.com/alessio-siviero/DemoFirmware-CICD/security/advisories/new>

Please include: affected version(s), component, reproduction steps or proof of
concept, impact assessment, and any suggested remediation.

## What to expect

| Step | Commitment |
| --- | --- |
| Acknowledgement | within **5 business days** |
| Triage and severity assessment (CVSS v3.1) | within 10 business days |
| Remediation plan communicated to the reporter | with the triage result |
| Fix and security release | without undue delay, according to the severity-based targets in [docs/VULN-HANDLING.md](docs/VULN-HANDLING.md) |
| Coordinated public disclosure | after a fix is available, by default within 90 days of the report, agreed with the reporter |

We will keep you informed of progress throughout the process, credit you in
the security advisory (unless you prefer otherwise), and publish fixed
vulnerabilities through GitHub Security Advisories together with the security
release notes.

## Safe harbor

We consider security research conducted in good faith under this policy to be
authorized. We will not initiate legal action against researchers who:

- act in good faith, avoiding privacy violations, data destruction and
  service degradation;
- do not exploit findings beyond what is necessary to demonstrate the issue;
- give us a reasonable time to remediate before public disclosure;
- do not access, modify or exfiltrate data that does not belong to them.

If in doubt about the scope of this policy, contact <psirt@mooves.it> first.

## Scope

In scope: firmware source code in this repository, the Yocto layer
`meta-demofirmware`, release artifacts, and the CI/CD pipelines defined in
`.github/workflows/`.

Out of scope: GitHub platform vulnerabilities (report to GitHub), third-party
upstream components (we will help route reports to the right maintainer, and
we track them via our SBOM-based vulnerability monitoring).
