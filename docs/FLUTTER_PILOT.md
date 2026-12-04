# Flutter developer pilot

This is an early developer evaluation using invented data only. Independent
feedback has not yet been collected. Automated checks are engineering evidence,
not external adoption. Do not use this build for patient care or research data.

## Get the Android build

Use the artifact from a **successful** `Flutter checks` run on
`chore/open-source-readiness-2026-12-04`. The artifact expires after seven days.
It contains a debug-signed APK, its SHA-256/build identity, and the native Android
acceptance report. Check that its commit matches the run you reviewed.

The verified package name is `com.medresearch.assistant.pilot`; its launcher label
is **Synthetic Research Pilot**. The normal app is
`com.medresearch.assistant`. The pilot installs alongside it. Never replace the
normal app with a manually modified build. Android installation of a debug APK
may require allowing installation from the chosen file manager.

The welcome screen requires acknowledgement and the app keeps an orange
**SYNTHETIC DATA** banner visible. The initial, public demonstration PIN is
**2468**. It is not a private credential. Use only invented records and images.
The pilot seeds one project, six field types, and three example entries once;
edits survive reopening. Its database, key, PIN and drafts use a separate
directory/key namespace and never import the normal app's legacy preferences.
The pilot uses system fonts so it does not need a font download on first launch.

## A 15-minute trial

1. Open the app, accept the synthetic-data notice and unlock with `2468`.
2. Open the example study. Inspect the three invented entries. Edit an example
   score and flag, save, and confirm the entry list reflects the change.
3. Start a new entry with an invented participant code. Fill text, number, date,
   dropdown and flag fields. Leave the optional image empty, or use an invented
   image that has no identifiable information or location metadata.
4. Leave an unfinished entry, close and reopen the app, then return to the same
   project and check its draft. Save a completed entry and reopen it.
5. Export **synthetic** CSV and inspect it in a spreadsheet: row count, field
   headings, Arabic text if entered, and date/flag values. CSV exports are
   plaintext files; delete the exported sample when finished.
6. Try a narrow screen, larger text and Arabic input. Report any unclear action,
   overflow, missing label or data change using the pilot feedback issue form.

Do not attach database files, secure-store exports, logcat dumps, actual PINs,
patient images or real records. A short synthetic reproduction is sufficient.
There is no feedback submission or tracking built into this pilot. Opening a
public GitHub issue is an explicit action you choose to take.

## Build and inspect the source

Use Flutter **3.35.6** / Dart **3.9.2**, Java 17 and an Android SDK with platform
36. The CI emulator is Android API 35, x86_64. From a clean checkout of the branch:

```sh
flutter pub get --enforce-lockfile
dart run build_runner build --delete-conflicting-outputs
flutter test -j 1
python3 tool/build_evaluation.py --mode pilot
```

The build script copies Git-listed source into ignored `build/evaluation_source`,
changes only that copy's Android application ID, builds a debug APK, then uses
`aapt` to verify the packaged identity before copying it into
`build/evaluation_artifacts`. The normal app target and ID are unchanged. Run
with `ANDROID_HOME` set to the SDK root. Do not distribute an APK built by
directly invoking `lib/pilot_main.dart` under the production application ID.

The disposable copy also bounds Gradle memory/workers and disables Jetifier.
The first Android build exhausted its heap rewriting a Flutter engine JAR;
the acceptance build checks the current AndroidX plugins without this transform.
See [Android's build guidance](https://developer.android.com/build/optimize-your-build#disable-the-jetifier-flag).
These resource settings do not edit the normal app's Gradle properties.

Issue forms are served from GitHub's default branch. While this work remains on
a separate branch, copy the pilot form's build/environment/steps/results fields
into an ordinary issue if the named form is not yet available in the issue UI.

For native migration acceptance on a dedicated emulator:

```sh
python3 tool/run_android_acceptance.py --device emulator-5554 --run-id my-unique-test-001
```

Each phase builds/replaces only `com.medresearch.assistant.upgradetest`: create
an old-format synthetic Isar database/PIN/draft, migrate in a new process, then
reopen in a third process. A unique run ID prevents accidental fixture reuse.
The report checks native secure-store persistence, record IDs/links/values,
draft/PIN preservation, verified legacy cleanup and the same encryption key
after restart. It does not test a physical device's hardware security, power
loss, Android backup/restore, iOS Keychain or migration of external image files.
See [storage migration](STORAGE_MIGRATION.md) for remaining release gates.

## Useful contributions

See [candidate contribution tasks](PILOT_CONTRIBUTIONS.md) and
[CONTRIBUTING](../CONTRIBUTING.md). A helpful issue or reproducible usability
finding is welcome. No star, fork, positive review or PR is required to try it.
Package extraction will wait for a separate real consumer and a clear API need;
see [the Dart package plan](DART_PACKAGE_PLAN.md).
