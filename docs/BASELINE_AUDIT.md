> Historical initial audit: the state column describes the first readiness commit. Follow-up encrypted storage and PIN migration are documented in [STORAGE_MIGRATION.md](STORAGE_MIGRATION.md) and [PRIVACY.md](PRIVACY.md).

# Baseline audit — 2026-12-04

Read-only baseline of `zezo12322/med-research-assistant`, before this branch's changes. Reference commit: [`e78fc3613dcf0e2c62a73e2743ab90cf2ecde629`](https://github.com/zezo12322/med-research-assistant/commit/e78fc3613dcf0e2c62a73e2743ab90cf2ecde629). These are dated observations, not live statistics.

## GitHub activity

| Measure | Observed baseline | Evidence/method |
| --- | --- | --- |
| Visibility/default branch | Public, `main`; not archived | [Repository API](https://api.github.com/repos/zezo12322/med-research-assistant) |
| Stars | 0 | Repository `stargazers_count` |
| Forks | 0 | Repository `forks_count` |
| GitHub contributors | 1: `zezo12322`, 5 contributions | [Contributors](https://api.github.com/repos/zezo12322/med-research-assistant/contributors?per_page=100); all pages requested through GitHub CLI |
| Total PRs | 0 | [All-state PR list](https://api.github.com/repos/zezo12322/med-research-assistant/pulls?state=all&per_page=100&page=1) returned an empty array |
| Merged external PRs | 0 | There are no PRs at all |
| Unique external authors with merged PRs | 0 | Same evidence; counts people separately from PRs |
| Open issues | 0 | Repository `open_issues_count`, with zero PRs |
| Commits | 5 | Full clone and `git rev-list --count` at the baseline SHA |
| Last commit | 2025-10-21 | Baseline commit metadata |
| GitHub Actions runs | 0 | [Actions runs](https://api.github.com/repos/zezo12322/med-research-assistant/actions/runs?per_page=100&page=1), `total_count: 0` |

For future snapshots, define an external PR as merged (`merged_at` present), authored by someone other than the owner/known maintainers, excluding bots. Count distinct human author logins separately. GitHub associations do not prove independence. This task's AI-assisted maintainer changes must not be counted as external community adoption.

GitHub Fetch did not permit the contributors endpoint, so that read used authenticated `gh api .../contributors --paginate`. No private account emails or credentials were included in this report. Package downloads, dependents, active users and institutional use were not measured. No Claude eligibility determination was performed; the older conversation is not current evidence.

## Source, licence and reproducibility

- 166 tracked files, including 22 Dart files under `lib/`; this is an application repository, not only a README.
- One Dart widget test, no `.github/workflows` files. The original test constructed a Riverpod consumer without `ProviderScope`; no baseline passing test run was established.
- The lockfile requires Dart >=3.9.0 and Flutter >=3.35.0, while several setup documents claimed 3.0+. The original README badges name Flutter 3.35.6 and Dart 3.9.2.
- Isar-generated `.g.dart` files are ignored and must be generated after dependency installation. Pubspec referenced two missing asset directories.
- Both an active export screen under `features/export` and an older screen under `features/projects` contain duplicated CSV logic. `project_details_screen.dart` imports the former.
- GitHub reported licence `NOASSERTION` / Other. `LICENSE` contained the standard MIT text plus a bilingual research disclaimer. This branch separates those texts without changing their wording; recognition by GitHub's default-branch detector needs checking after merge.
- A contribution guide existed but included placeholder clone/contact details, obsolete formatting commands, incomplete feature status and references to disabled Discussions. There was no standalone code of conduct, issue form or security-reporting policy.
- Native platform folders are present. Native builds, release signing, biometrics, full offline behavior and real-device data lifecycle were not validated by this audit. Android release signing currently points at debug signing.

## Privacy and security findings

| Priority | Source evidence | State in this branch |
| --- | --- | --- |
| High | Isar is opened without app-level encryption; Inspector was always enabled | Inspector disabled; encryption remains an explicit blocker |
| High | Draft JSON is stored in SharedPreferences; image references have no verified encrypted storage/retention boundary | Documented; migration requires separate design and device tests |
| High | PIN ciphertext uses a public bundled key and fixed IV | Unsafe storage remains; the valid 32-byte key and IV are unchanged pending a tested migration |
| High | PIN read failures deleted the saved PIN; replacement deleted the old PIN before encrypting a new one | Removed those implicit deletions; added regression tests |
| Medium | Auth/storage logging exposed encrypted fragments, lengths and verification outcomes | Credential-related logging removed from these two services |
| Medium | User-controlled labels/values enter CSV without spreadsheet formula protection; project names enter file names | Shared protection and file-name sanitisation added to both CSV screens |
| Medium | CSV remains plaintext and persists after sharing; no verified export expiry or de-identification | Documented, not claimed solved |
| Medium | google_fonts calls may fetch fonts on platforms permitting network access | Offline/privacy claims corrected; asset/network verification still needed |

See [PRIVACY.md](PRIVACY.md) for the data flow and prerequisites for any real-data evaluation. A lock screen is not evidence of encrypted records, regulatory compliance or clinical validation.

## Sensitive-file review scope

At the baseline SHA, no tracked CSV/TSV, database, DICOM, private-key or signing-key files were found by the selected extension inventory. Across all five reachable commits, 165 distinct blobs were checked for private-key headers, common GitHub token patterns and AWS access-key IDs; those selected patterns produced no hits. This does not establish absence of other secrets or medical data. Image contents, unreachable/deleted remote objects, devices, backups and external systems were not forensically audited.

The known bundled application encryption constant is an insecure design finding, not a newly discovered external-service credential. No patient dataset or live credential was added, uploaded or used for tests. No outreach messages, fabricated issues, artificial contributions, package publication, deployment or default-branch merge were performed by this work.

## Follow-up gates

Keep passing reproducible checks, resolve the high-priority storage/authentication blockers, validate native workflows with synthetic data, and then test the [package proposal](DART_PACKAGE_PLAN.md) with a real second consumer. A useful public project and verifiable external contributions matter more than an assumed vendor-programme threshold.
