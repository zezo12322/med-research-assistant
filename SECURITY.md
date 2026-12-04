# Security reporting

The development branch encrypts research records and drafts using AES-GCM and stores PINs/master keys through OS secure storage. It has no independently audited security release. Read [privacy boundaries](docs/PRIVACY.md) and [the upgrade protocol](docs/STORAGE_MIGRATION.md); use synthetic data for evaluation.

## Report privately

Email **zeyadelshreef9@gmail.com**, the maintainer contact already published by the project. Include the affected commit/version, impact and reproduction using invented data. Do not attach patient records, credentials, keys, full device dumps or unsanitised logs.

Do not open a public issue containing an exploitable security report. GitHub private vulnerability reporting has not been confirmed as enabled; email is the documented route. No acknowledgement or remediation deadline is promised.

The maintainer can coordinate a fix and disclosure after reviewing a report. Exposed external credentials must be rotated; deleting a current file does not remove Git history.

## Scope

The current development branch is maintained; no tagged-release support window is established. Storage upgrades, keystore availability, PIN handling, recovery, biometrics, lifecycle locking, image handling, CSV exports, dependencies and backup behavior are in scope.

Native hardware-backed storage, real-device upgrades, production signing and image/export protection remain release gates. CI and narrow repository hygiene checks do not certify absence of sensitive data, all secrets or security flaws.
