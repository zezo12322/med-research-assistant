# Med Research Assistant

A Flutter prototype for offline research forms, project management, data entry and CSV export. The source is public; clinical deployment and protection of identifiable medical data have **not** been validated.

**Use synthetic data while evaluating or contributing.** The Isar database, drafts and CSV exports are not encrypted by this app. The PIN implementation has known limitations. Read [privacy and security limitations](docs/PRIVACY.md) before use. This project does not claim regulatory compliance or eligibility for any vendor programme.

## What is in the source

- Custom fields: text, number, date, dropdown, boolean and image references.
- Project and entry storage in Isar, with Riverpod state management.
- PIN and biometric screens; these are not a substitute for encrypted data storage.
- CSV export and an explicit share action. Images are represented by a marker, not embedded.

Android and iOS are the intended targets. Other platform folders are generated scaffolding, not evidence of supported builds. Arabic documentation is available in [README_AR.md](README_AR.md); full Arabic UI localisation is unfinished.

## Run a development copy

The committed lockfile requires Dart >=3.9.0 and Flutter >=3.35.0. CI uses **Flutter 3.35.6 / Dart 3.9.2** to match the version documented by the original project.

```sh
git clone https://github.com/zezo12322/med-research-assistant.git
cd med-research-assistant
flutter pub get --enforce-lockfile
dart run build_runner build --delete-conflicting-outputs
flutter run
```

Use an emulator or a test device containing no real patient data. Do not regenerate native platforms over an existing deployment. Native builds, biometric hardware and platform permissions require separate device checks.

## Checks

```sh
python tool/check_repository.py
dart format --output=none --set-exit-if-changed lib/features/export/services test
flutter analyze --no-fatal-infos
flutter test
```

Run dependency installation and code generation first. CI fails on analyzer errors and warnings; existing informational lints are reported without blocking. Formatting is enforced on the new export utilities and tests; older source formatting is a separate cleanup.

Tests cover spreadsheet formula protection, CSV round trips, field formatting, export file names, credential retention after a failed read, and rendering a locked screen. They do not certify database encryption, biometric behavior, native builds or a complete patient-data workflow.

## Contribute

Start with [CONTRIBUTING.md](CONTRIBUTING.md), our [Code of Conduct](CODE_OF_CONDUCT.md), and the [adoption roadmap](docs/ADOPTION_ROADMAP.md). Bug and feature templates ask for synthetic examples only. Do not attach patient records, medical images, database files, credentials or unsanitised logs to public issues.

Report security concerns privately using [SECURITY.md](SECURITY.md).

## Package direction

[The Dart package proposal](docs/DART_PACKAGE_PLAN.md) is grounded in the existing field model and duplicated CSV export code. A small, plugin-free export boundary now has tests inside the app. No independent package has been published, and no package downloads or downstream adopters are claimed.

## Project evidence

The [dated baseline audit](docs/BASELINE_AUDIT.md) records measured GitHub activity and its method. Counts are a snapshot, not live badges or adoption promises. Automated or maintainer-authored changes must not be presented as external community contributions.

## Licence and research disclaimer

Code is distributed under [MIT](LICENSE). The original bilingual [research disclaimer](DISCLAIMER.md) is preserved separately. Institutions and data controllers must make their own deployment, consent and privacy decisions.

Older setup and architecture documents are retained as historical notes; the current README and privacy document take precedence where those notes describe planned features or unverified security properties.
