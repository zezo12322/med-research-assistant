# Contributing

We welcome useful fixes, tests, documentation, accessibility work and feedback from people evaluating the app with synthetic data. English and Arabic reports are welcome.

Read [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) and [docs/PRIVACY.md](docs/PRIVACY.md) first. Never upload patient records, clinical images, identifiers, database dumps, signing keys or unsanitised device logs. Use entirely invented examples, including in screenshots and recordings. Use [SECURITY.md](SECURITY.md) for private security reports.

## A reproducible development setup

Use Flutter 3.35.6 (Dart 3.9.2), Git and Python 3 for the repository hygiene check.

```sh
git clone https://github.com/YOUR-ACCOUNT/med-research-assistant.git
cd med-research-assistant
git switch -c fix/describe-the-problem
flutter pub get --enforce-lockfile
dart run build_runner build --delete-conflicting-outputs
```

Fork on GitHub first and replace YOUR-ACCOUNT with your own account. Generated Isar files are ignored; regenerate them instead of committing them. The app lockfile is committed. Discuss dependency upgrades separately and explain any lockfile change.

## Before opening a pull request

```sh
python tool/check_repository.py
python tool/check_dart_format.py
flutter analyze --no-fatal-infos
flutter test -j 1
git diff --check
```

Format changed Dart files with `dart format PATH`. CI enforces formatting for maintained storage/repository boundaries, export utilities and tests, and fails on analyzer errors and warnings. Existing informational lints are visible but non-blocking. Do not add blanket ignores to make a check pass.

For UI, biometric, camera or storage changes, also describe the physical device/emulator and OS used. Automated tests do not exercise native permission prompts or prove data safety. A documented limitation is better than an invented passing result.

## Choose a real task

See [the roadmap](docs/ADOPTION_ROADMAP.md). Before a large change, open a feature proposal with the user problem, current behavior and acceptance criteria. Small fixes can go directly to a PR.

- Tests should check observable behavior and meaningful failure cases.
- Use the existing feature directories. Keep pure formatting code separate from widgets, Isar, file access and sharing.
- Preserve existing records, field IDs and database schemas. Storage or PIN migrations need recovery tests and device validation before release.
- Keep changes focused; avoid unrelated reformatting and dependency updates.
- Describe accessibility and RTL consequences when changing UI.
- Do not claim encryption, compliance or platform support without reproducible evidence.

## Review and attribution

A PR should explain the problem, resulting behavior, validation performed and remaining limitations. The template provides a short checklist. Reviewers may ask for smaller changes or more evidence before merge. Maintainers decide what to merge; no response time or acceptance is guaranteed.

Git history and merged PRs record attribution. AI assistance is welcome when disclosed in the PR; the author remains responsible for understanding and reviewing the work. Maintainer changes, bot changes and AI-generated edits are not evidence of unique external contributors.

Do not create trivial PRs, duplicate issues or artificial activity to increase adoption counts. We value fixes used by real people and independently reviewed contributions.

## Contact

Use GitHub Issues for public, synthetic bug reports and feature proposals. Use the private contact in [SECURITY.md](SECURITY.md) for sensitive reports. GitHub Discussions is not currently enabled.

Storage changes must follow [the verified migration protocol](docs/STORAGE_MIGRATION.md). Do not remove legacy schemas or alter app IDs/signing identity before native upgrade validation. Native Isar test binaries are downloaded by the tests; run with one worker to avoid concurrent downloads.
