import 'package:encrypt/encrypt.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Legacy PIN persistence. A bundled key is not a secure credential store.
/// Kept compatible until a tested platform-storage migration is available.
class SecureStorageService {
  static const String _pinKey = 'encrypted_user_pin';
  static const String _biometricKey = 'biometric_enabled';

  // Legacy bundled key: valid length, but public and shared by all installs.
  // Changing it requires a tested migration. See docs/PRIVACY.md.
  static const String _encryptionKeyString = 'MedResearchAssistant_Key_2025_v1';

  // Legacy fixed IV retained only for compatibility, not as a design example.
  static const String _ivString = 'MedResearch_IV16';

  // Use getters to ensure consistent key and IV
  static Key get _key => Key.fromUtf8(_encryptionKeyString);
  static IV get _iv => IV.fromUtf8(_ivString);
  static Encrypter get _encrypter => Encrypter(AES(_key));

  /// Persist a PIN with the legacy encryption format.
  static Future<bool> savePin(String pin) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Encrypt the PIN
      final encrypted = _encrypter.encrypt(pin, iv: _iv);
      final encryptedString = encrypted.base64;

      // Save to SharedPreferences
      final saved = await prefs.setString(_pinKey, encryptedString);

      return saved;
    } catch (e) {
      return false;
    }
  }

  /// Attempt legacy decryption without resetting an unreadable credential.
  static Future<String?> readPin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encryptedString = prefs.getString(_pinKey);

      if (encryptedString == null) {
        return null;
      }

      try {
        // Decrypt the PIN
        final encrypted = Encrypted.fromBase64(encryptedString);
        final decrypted = _encrypter.decrypt(encrypted, iv: _iv);

        return decrypted;
      } catch (e) {
        // Preserve unreadable credentials; a read failure must not reset the PIN.
        return null;
      }
    } catch (e) {
      return null;
    }
  }

  /// Check if PIN exists
  static Future<bool> hasPin() async {
    final prefs = await SharedPreferences.getInstance();
    final exists = prefs.containsKey(_pinKey);

    return exists;
  }

  /// Delete PIN
  static Future<bool> deletePin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.remove(_pinKey);
    } catch (e) {
      return false;
    }
  }

  /// Save biometric enabled state
  static Future<bool> setBiometricEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setBool(_biometricKey, enabled);
    } catch (e) {
      return false;
    }
  }

  /// Read biometric enabled state
  static Future<bool> isBiometricEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_biometricKey) ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Clear all secure data
  static Future<bool> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_pinKey);
      await prefs.remove(_biometricKey);
      return true;
    } catch (e) {
      return false;
    }
  }
}
