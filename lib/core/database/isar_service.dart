import 'package:path_provider/path_provider.dart';
import '../storage/secure_storage_service.dart';
import '../storage/storage_adapters.dart';
import 'encrypted_database.dart';
import 'legacy_research_source.dart';
import 'research_snapshot.dart';

/// Existing app entry point; Isar now holds authenticated ciphertext only.
class IsarService {
  static EncryptedDatabase? _database;
  static Future<void>? _opening;
  static EncryptedDatabase get instance =>
      _database ?? (throw StateError('Encrypted storage not initialized'));

  static Future<void> initialize() => _opening ??= _initialize();
  static Future<void> _initialize() async {
    try {
      await SecureStorageService.instance.readPin();
      await SecureStorageService.instance.isBiometricEnabled();
      final directory = await getApplicationDocumentsDirectory();
      _database = await EncryptedDatabase.open(
        directory: directory.path,
        secrets: const PlatformSecretStore(),
        legacy: LegacyResearchSource(directory.path, SharedLegacyPreferences()),
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  static Future<void> close() async {
    await _database?.close();
    _database = null;
    _opening = null;
  }

  static Future<void> clearAllData() => instance.transact<void>((state) {
        state.addAll(emptySnapshot());
      });
}
