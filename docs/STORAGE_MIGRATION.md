# Encrypted-storage upgrade and recovery

Status: implemented on the development branch, with synthetic migration/fault tests. Native device acceptance remains required before release. This document supersedes the initial baseline's plaintext-storage findings for new writes.

## Format and key ownership

- Source: the original `default.isar` collections and `draft_*` SharedPreferences entries.
- Destination: `research_encrypted_v1.isar`, containing one `SecurePayload` envelope. All application rows, IDs, values, drafts and source fingerprints are encrypted together.
- Cipher: cryptography 2.9.0 AES-256-GCM, random 12-byte nonce per encryption, 16-byte authentication tag, and application/version-specific authenticated additional data.
- Key: a fresh random 32-byte secret, written to and read back from the OS secure-storage backend before a destination file is opened. A missing key for an existing encrypted file is an error.
- Commit durability: Isar transactions with relaxed durability disabled. Readers see the last committed snapshot; failed updates do not publish partial in-memory state. Concurrent writes inside the app are serialised.

Isar headers and schema metadata are not encrypted. Application content is. The adapter is intended for the current single-process/single-isolate app; it is not a general multi-isolate database service.

## Migration sequence

1. Recover the known legacy PIN format if present. Verify the staged secure PIN and active pointer before removing the old preference. An unreadable old PIN is retained and stops the upgrade.
   Legacy credentials retain their exact character content, including Arabic digits or letters accepted by the old length-only setup. New PINs require 4–6 ASCII digits; those rules are not applied retroactively.
2. Check the secure key and activation state. Never replace an existing key or silently recreate a previously initialised database.
3. Read every original project, field, entry, field value and link inside an Isar read transaction, including orphaned historic values. Read and validate all existing draft JSON.
4. Encrypt into a separate database file and commit. No source collection or preference is changed at this point.
5. Close and reopen the destination. Authenticate, decrypt and compare the complete snapshot, then validate its data schema.
6. Record verified activation in OS secure storage. Re-read the source and compare fingerprints. If it changed, preserve both copies and stop.
7. Remove the old Isar file through Isar's close/delete API and remove the imported draft preferences. A cleanup interruption leaves the verified encrypted destination available for the next retry.

Every subsequent start authenticates the destination first and retries any remaining validated cleanup. It never imports old data over an already committed destination.

## Interruption/recovery cases

| Failure | Result |
| --- | --- |
| Secure-key/PIN write or readback fails | Source remains; startup is blocked and can be retried |
| Stop before destination commit | Original database and drafts remain; retry imports them |
| Stop after commit but before cleanup | Both copies remain; retry authenticates the existing destination |
| Draft cleanup fails after database cleanup | Encrypted records and drafts remain; remaining preferences are retried |
| Legacy database/draft changes during upgrade | Both versions are retained; automatic destructive cleanup is refused |
| Key disappears, wrong key, MAC tampering or unsupported version | Existing destination is retained; no automatic reset or key generation |
| Encrypted file disappears after activation | Empty replacement is refused |

The startup screen provides a generic Retry action and does not print patient content or keys. For a persistent failure, keep the existing app installation and files. Recovery requires access to the original device/key and a separately reviewed repair; a reset/downgrade is not an automatic recovery path.

## Automated evidence

Tests create native Isar files with all six field types, Arabic text, nullable fields, archived projects, stable IDs/timestamps, explicit links and orphan values. They compare the complete migrated tables and drafts, close/reopen the destination, and verify the old source is removed only after successful verification.

Additional tests cover interruptions at each migration boundary, failed secure writes/readbacks and pointer activation, failed cleanup, concurrent draft writes, normal repository CRUD, wrong/missing keys, changed source data, missing destination files, authentication-tag tampering and startup/PIN-setup blocking. A byte scan checks that known synthetic markers and the master key are absent from new on-disk files in UTF-8 and UTF-16 encodings. This is evidence about the fixtures, not a forensic guarantee about all device storage.

## Native-device release checklist

Use a dedicated emulator/test device and fully invented records. Keep the same application ID and signing identity.

1. Install the old app, populate projects/fields/entries/drafts and set a PIN; include all field types and images containing no real records.
2. Upgrade without uninstalling. Enter the old PIN and compare every record, field, timestamp and draft.
3. Force-stop and relaunch; then reboot and unlock the device. Confirm the same PIN and records remain accessible.
4. Exercise temporarily unavailable/locked secure storage. Confirm Retry is shown and no new-PIN or empty-database fallback appears.
5. Confirm new writes and draft edits persist, old plaintext database/preferences are removed, and files contain no known fixture text.
6. Test camera, background/foreground and biometric flows. Verify native permissions and production signing separately.
7. Document OS/plugin versions, results, data volume and backup behavior. Do not use real patient data to obtain this evidence.

No native-device result is implied by a passing desktop/Linux test suite.

Implementation references: [cryptography AES-GCM and nonce handling](https://pub.dev/packages/cryptography), [flutter_secure_storage 9.2.4 platform configuration](https://pub.dev/packages/flutter_secure_storage/versions/9.2.4). The pinned Isar 3.1.0+1 API and original models are retained for legacy reads.
