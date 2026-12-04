import 'credential_store.dart';
import 'storage_adapters.dart';

/// Compatibility facade for existing callers. New credentials use OS storage.
class SecureStorageService {
  static final instance =
      CredentialStore(const PlatformSecretStore(), SharedLegacyPreferences());
  static Future<bool> savePin(String pin) => instance.savePin(pin);
  static Future<String?> readPin() => instance.readPin();
  static Future<bool> hasPin() => instance.hasPin();
  static Future<bool> deletePin() => instance.deletePin();
  static Future<bool> isBiometricEnabled() => instance.isBiometricEnabled();
  static Future<bool> setBiometricEnabled(bool enabled) async {
    await instance.setBiometricEnabled(enabled);
    return true;
  }

  static Future<bool> clearAll() async {
    await instance.deletePin();
    await instance.setBiometricEnabled(false);
    return true;
  }
}
