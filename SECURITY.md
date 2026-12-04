# Security reporting

This is a research-data prototype with unresolved storage and authentication risks. It has no independently audited security release. Read [docs/PRIVACY.md](docs/PRIVACY.md) before evaluation and use synthetic data only.

## Report privately

Email **zeyadelshreef9@gmail.com**, the maintainer contact already published in the project README. Use a short description, affected commit/version, impact and steps using synthetic data. Do not attach real patient data, private keys or complete device/database dumps.

Do not open a public issue containing an exploitable security report. GitHub private vulnerability reporting has not been confirmed as enabled; email is the documented route. No acknowledgement or remediation deadline is promised.

The maintainer can coordinate a fix and public advisory after reviewing the report. If a credential has been exposed, its owner must rotate it; deleting the current file does not remove Git history.

## Scope and supported versions

Only the current development branch is being maintained; no support window for tagged releases is established. Reports about native storage, backup behavior, PIN recovery, biometric prompts, lifecycle locking, image handling, CSV exports and dependencies are in scope.

CI hygiene checks detect only selected file extensions and credential patterns. They do not prove that a repository, binary or dataset contains no sensitive data.
