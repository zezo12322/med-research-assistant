# Privacy and security limitations

This document describes observed source behavior, not a compliance assessment or a certification. Evaluate using synthetic data only. The project has not demonstrated that it is suitable for identifiable patient information.

## Where data goes

| Data | Source behavior | Consequence |
| --- | --- | --- |
| Projects, entries, field values | Isar in the application documents directory | No app-level database encryption is configured |
| Draft forms | JSON in SharedPreferences, keyed by project | Unencrypted values persist outside Isar |
| PIN | Legacy AES ciphertext in SharedPreferences using a key and fixed IV bundled in source | Recoverable by someone who can inspect the app; not a secure credential store |
| Images | Picker paths are held as field values/references | No verified encrypted image vault, retention policy or complete image deletion |
| CSV | Plaintext in the documents directory; share sheet after a user action | Exports persist; recipients and destination apps can retain copies |
| Fonts | google_fonts is used without bundled fonts or runtime-fetch opt-out | Network access may occur where the platform permits it; fully offline behavior is unverified |

No cloud sync, analytics client or patient-data upload client was identified in the reviewed Dart source. This is not a network traffic audit. Sharing, OS backup and dependencies must be considered separately. Isar Inspector is disabled by this readiness change.

## Authentication limits

The legacy AES key has a valid 32-byte length, but is bundled with a fixed IV and shared across installations. A local synthetic test confirmed that PIN saving can succeed. This does not make the storage secure. No key bytes are reproduced here. A secure fix needs a tested migration and recovery design, not simply a new constant that could make stored credentials unreadable.

This branch removes credential-related logging, retains an unreadable PIN instead of deleting it during a read, and avoids deleting an old PIN before preparing its replacement. These changes reduce data-loss/reset risks; they do not fix the underlying storage scheme.

There is no verified PIN attempt throttling, OS-keystore migration, secure recovery, reliable authentication-error state or complete lifecycle/screen-capture protection. Biometric settings and hardware behavior need device tests. Do not treat the lock screen as an encryption boundary.

## Export limits

Both CSV screens use shared text protection for formula-like cells and safe file names. A leading apostrophe is added to risky text (including headers), and is part of the exported data. Valid finite numeric fields retain their signed values. Images export as a marker. This protection is not de-identification or a guarantee about every spreadsheet importer.

Exports remain plaintext and can contain identifiers from any field. Review content and sharing destinations. No automatic export expiry or secure deletion is implemented.

## Before any real-data pilot

1. Design storage, draft and image protection with platform-keystore-backed key management; test migration, recovery and rollback without losing existing records.
2. Harden PIN setup and replacement, model read failures explicitly, add attempt controls, and test background/foreground, camera and biometric flows on Android and iOS.
3. Define deletion, backup, retention and export policies. Verify OS backups and temporary files on real devices.
4. Verify platform permissions and release signing; the Android release configuration currently uses debug signing. Complete a native build and permission review.
5. Test fonts and offline behavior; bundle required font assets with their licences or choose a documented fallback.
6. Have the responsible institution assess the intended workflow, consent, access controls and applicable obligations.

No HIPAA, GDPR or other regulatory compliance claim is made. There is no evidence here establishing Claude programme eligibility.

## Contributing safely

Public examples must be invented, not copied from clinical systems. Removing a name alone is insufficient. Do not commit exports, medical images, databases, tokens, screenshots of real records or unsanitised logs. The repository check is a narrow guardrail and cannot identify all sensitive data.
