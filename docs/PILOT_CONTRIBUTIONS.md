# Candidate tasks for Flutter developers

These are proposals based on existing code, not filed issues, confirmed user
reports or completed contributions. Reproduce the need and agree scope in an
issue before a larger change. Use invented data in all examples.

| Candidate | Existing code to inspect | Useful outcome and evidence |
| --- | --- | --- |
| Accessible data-entry controls | `lib/features/projects/presentation/screens/data_entry_screen.dart` | Check labels, focus order, larger text and screen-reader behavior for all six field types. Attach a synthetic reproduction and a focused widget test for any fix. |
| Draft write frequency | Same screen's auto-save calls; `lib/core/database/encrypted_database.dart` | Measure writes while typing a synthetic form. Propose debouncing only with navigation/background flushing and a test that the latest draft survives reopening. Preserve migration behavior. |
| CSV identifier needs | `lib/features/export/presentation/screens/export_screen.dart` and `lib/features/projects/presentation/screens/export_screen.dart`; `lib/features/export/services/csv_export_utils.dart` | Check the shortened entry ID with two invented UUIDs sharing their first eight characters. Discuss compatibility before changing export columns; cover stable unique IDs and spreadsheet formula handling. |
| Arabic input and layout | Project/form/data-entry screens | Record the exact text scale, screen size and direction when reproducing an overflow or ambiguous control. Do not claim full Arabic localization from Arabic input support alone. |
| Reusable export API | Existing CSV builder and tests; `docs/DART_PACKAGE_PLAN.md` | Find a separate actual consumer with a concrete input/output need first. Record that use case and assess whether a small Dart-only API can serve both consumers without app models. |

Avoid changes to native database versions or encryption formats as a starter
task. These require migration review, failure-path tests and device evidence.
Follow [CONTRIBUTING](../CONTRIBUTING.md) and [SECURITY](../SECURITY.md).

## Recording real feedback

Keep engineering checks and external feedback distinct. Until someone actually
tries the pilot, the external-results fields below remain empty. Record only
what the tester consents to make public; never invent identities or outcomes.

| Date | Reviewed build commit | Tester-provided public issue/link | Device/API | Synthetic task tried | Observed result | Follow-up PR and status |
| --- | --- | --- | --- | --- | --- | --- |

Repository stars and forks do not establish clinical validity or independent
package use. Maintainer/automation activity is not an external contribution.
