# Med Research Assistant

A Flutter prototype for offline research forms, project management, data entry and CSV export. The source is public; clinical deployment and protection of identifiable medical data have **not** been validated.

**Use synthetic data while evaluating or contributing.** Research records and drafts now use AES-256-GCM encrypted storage, with the master key and PIN in OS secure storage. Images and CSV exports have separate privacy limits; native device validation is still required. Read [privacy and security limitations](docs/PRIVACY.md) before use. This project does not claim regulatory compliance or eligibility for any vendor programme.

## What is in the source

- Custom fields: text, number, date, dropdown, boolean and image references.
- Encrypted project, entry, field-value and draft snapshots in Isar transactions, with Riverpod state management.
- OS-backed PIN storage and a verified upgrade path from the original database/drafts/PIN format; see [storage migration](docs/STORAGE_MIGRATION.md).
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
python tool/check_dart_format.py
flutter analyze --no-fatal-infos
flutter test -j 1
```

Run dependency installation and code generation first. CI fails on analyzer errors and warnings; existing informational lints are reported without blocking. Formatting is enforced on the storage/repository boundaries, export utilities and tests; generated code and older UI formatting are excluded.

Tests cover native Isar migration and reopen, exact record/draft preservation, keystore failures, interruption/retry, encryption tampering, concurrent writes, PIN migration and startup blocking, plus CSV protection and formatting. They use synthetic records and fake OS-secret adapters for fault injection; actual Android/iOS keystore behavior, native builds and complete device workflows require separate validation.

## Contribute

Flutter developers can follow the [synthetic pilot guide](docs/FLUTTER_PILOT.md)
for an isolated Android build, a short trial and reproducible feedback. The CI
pipeline includes a separate native Android migration acceptance job; only a
successful run produces its pilot artifact and report.

Start with [CONTRIBUTING.md](CONTRIBUTING.md), our [Code of Conduct](CODE_OF_CONDUCT.md), and the [adoption roadmap](docs/ADOPTION_ROADMAP.md). Bug and feature templates ask for synthetic examples only. Do not attach patient records, medical images, database files, credentials or unsanitised logs to public issues.

Report security concerns privately using [SECURITY.md](SECURITY.md).

## Package direction

[The Dart package proposal](docs/DART_PACKAGE_PLAN.md) is grounded in the existing field model and duplicated CSV export code. A small, plugin-free export boundary now has tests inside the app. No independent package has been published, and no package downloads or downstream adopters are claimed.

## Project evidence

The [dated baseline audit](docs/BASELINE_AUDIT.md) records measured GitHub activity and its method. Counts are a snapshot, not live badges or adoption promises. Automated or maintainer-authored changes must not be presented as external community contributions.

## Licence and research disclaimer

Code is distributed under [MIT](LICENSE). The original bilingual [research disclaimer](DISCLAIMER.md) is preserved separately. Institutions and data controllers must make their own deployment, consent and privacy decisions.

Older setup and architecture documents are retained as historical notes; the current README and privacy document take precedence where those notes describe planned features or unverified security properties.
