# Privacy and security boundaries

The current development branch encrypts research records and drafts and uses OS-backed credential storage. This is source behavior with automated tests, not a security certification, regulatory compliance assessment or approval for identifiable patient data. Use synthetic data for evaluation until device validation is complete.

## Storage map

| Data | Current behavior | Remaining boundary |
| --- | --- | --- |
| Projects, form fields, entries, field values, IDs, dates and draft contents | One AES-256-GCM authenticated snapshot inside a dedicated Isar database | Isar file headers, schema name, size and access patterns remain visible |
| Database key | Random 256-bit key in flutter_secure_storage; never derived from the app PIN or bundled in source | OS keystore/keychain availability and device security are required |
| PIN | Verified, staged two-slot OS secure-storage record with an activation pointer | App PIN protects the UI; it is not the database encryption key |
| Old database/drafts/PIN | Imported and removed only after destination verification | Failed migrations retain source material; prior backups/flash remnants cannot be securely erased by this migration |
| Images | Image paths are encrypted with the record | Actual camera/gallery files and EXIF have not been moved into an encrypted image vault |
| CSV | Plaintext export after an explicit user action; formula protection remains | Files persist and destination apps can retain copies; this is not anonymisation |
| Fonts | Existing google_fonts behavior | Fonts may fetch at runtime on platforms permitting network access |

The new Isar file contains ciphertext only for application records and drafts. Isar 3 does not provide native database encryption; its durable transactions store a single AES-GCM envelope, including encrypted application IDs and migration fingerprints. This does not encrypt the Isar file format itself.

## Upgrade safety

Read [STORAGE_MIGRATION.md](STORAGE_MIGRATION.md). The importer reads the existing default Isar database and every known draft key. It preserves complete rows, numeric and UUID IDs, timestamps, optional values, archive flags and entry/value link IDs. The app repository API remains available to the existing screens.

The destination uses a different file and schema, with fresh nonces and an authentication tag. It is closed and reopened, decrypted and compared with the full source snapshot before cleanup. Source fingerprints prevent cleanup if an older app or other writer changed the source. Interrupted cleanup is retried using the already verified destination.

Missing keys, corrupt envelopes, unsupported versions, unreadable PINs and unavailable secure storage block startup. They do not create an empty database, regenerate an existing database key or redirect the user to fresh PIN setup.

## Platform credential storage

The adapter uses flutter_secure_storage with Android encrypted SharedPreferences and Apple Keychain accessibility restricted to the unlocked device, without iCloud synchronisation. Other platforms use the plugin's OS backend. There is no fallback that saves new PINs or master keys in ordinary SharedPreferences.

The original fixed AES key/IV remains only in the legacy PIN importer, so existing installations can upgrade. It is never used to encrypt new records, drafts or credentials. PIN staging verifies the inactive slot before switching the active pointer and keeps the previous secure slot on a failed replacement.

Android app backup is disabled in the manifest. Existing backups are not revoked. Apple device-bound keys should not be assumed to accompany a database restored to another device. Loss of the key is a recovery failure, not permission to reset data.

## Limits before real-data use

- Run the documented upgrade, force-stop/restart and locked-device tests on Android and iOS with synthetic fixtures. Automated tests use real native Isar files but fake OS-secret stores for fault injection; they do not prove hardware keystore behavior.
- Keep application IDs, signing identity and OS keychain service stable during upgrades. Do not uninstall or clear app data as a troubleshooting step.
- Review images, exports, screenshot/background previews, backups, permissions, release signing and retention. Android release configuration still uses debug signing.
- The decrypted snapshot is held in process memory while the app runs. The UI lock does not erase all process memory or defend against a compromised/rooted OS.
- PIN attempt throttling and a complete recovery workflow are not implemented. The storage upgrade does not turn the app PIN into a cryptographic security boundary.
- This first encrypted adapter rewrites a complete snapshot per transaction. Benchmark representative synthetic workloads before large studies; it does not promise large-dataset performance.
- No network traffic audit, clinical validation or HIPAA/GDPR compliance assessment has been performed. No vendor programme eligibility is claimed.

No cloud sync, analytics client or patient-data upload client was added. Tests and public reports must contain invented data only.
