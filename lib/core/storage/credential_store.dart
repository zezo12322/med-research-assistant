import 'dart:convert';
import 'package:encrypt/encrypt.dart' as legacy;
import 'storage_adapters.dart';

/// OS-backed PIN storage. The old cipher is used only for importing credentials.
class CredentialStore {
  CredentialStore(this.secrets, this.preferences);
  final SecretStore secrets;
  final LegacyPreferences preferences;
  final _queue = StorageQueue();
  static const activeKey = 'research.pin.active.v2';
  static const legacyPinKey = 'encrypted_user_pin';
  static String slotKey(String slot) => 'research.pin.v2.$slot';

  static bool validPin(String pin) => RegExp(r'^\d{4,6}$').hasMatch(pin);

  Future<String?> _readActive() async {
    final slot = await secrets.read(activeKey);
    if (slot == null) return null;
    if (slot != 'a' && slot != 'b') {
      throw StateError('Invalid PIN activation record');
    }
    final stored = await secrets.read(slotKey(slot));
    if (stored == null) throw StateError('PIN unavailable');
    final record = jsonDecode(stored) as Map<String, dynamic>;
    if (record['version'] != 2 ||
        record['pin'] is! String ||
        (record['pin'] as String).isEmpty) {
      throw StateError('Invalid secure PIN record');
    }
    return record['pin'] as String;
  }

  Future<void> _activate(String pin, {bool legacyImport = false}) async {
    if (pin.isEmpty || (!legacyImport && !validPin(pin))) {
      throw ArgumentError('PIN must contain 4 to 6 digits');
    }
    final oldSlot = await secrets.read(activeKey);
    if (oldSlot != null && oldSlot != 'a' && oldSlot != 'b') {
      throw StateError('Invalid PIN activation record');
    }
    final next = oldSlot == 'a' ? 'b' : 'a';
    final record = jsonEncode({'version': 2, 'pin': pin});
    await secrets.write(slotKey(next), record);
    if (await secrets.read(slotKey(next)) != record) {
      throw StateError('PIN write not verified');
    }
    // The previous slot remains available if staging or pointer writing fails.
    await secrets.write(activeKey, next);
    if (await _readActive() != pin) {
      throw StateError('PIN activation not verified');
    }
  }

  Future<String?> _migrateAndRead() async {
    var pin = await _readActive();
    final old = await preferences.read(legacyPinKey);
    if (pin == null && old != null) {
      // This public key/IV must never be used for new writes.
      final cipher = legacy.Encrypter(
          legacy.AES(legacy.Key.fromUtf8('MedResearchAssistant_Key_2025_v1')));
      try {
        pin = cipher.decrypt(legacy.Encrypted.fromBase64(old),
            iv: legacy.IV.fromUtf8('MedResearch_IV16'));
      } catch (_) {
        throw StateError('Legacy PIN cannot be recovered automatically');
      }
      // Old setup checked length, not digit content. Preserve exact nonempty
      // legacy credentials rather than imposing the new-PIN policy on upgrades.
      if (pin.isEmpty) throw StateError('Invalid legacy PIN');
      await _activate(pin, legacyImport: true);
      if (await _readActive() != pin) {
        throw StateError('PIN migration not verified');
      }
    }
    if (pin != null && old != null) await preferences.remove(legacyPinKey);
    return pin;
  }

  Future<String?> readPin() => _queue.run(_migrateAndRead);
  Future<bool> hasPin() async => await readPin() != null;
  Future<bool> savePin(String pin) => _queue.run(() async {
        // Refuse to overwrite an unreadable legacy credential or inaccessible store.
        await _migrateAndRead();
        await _activate(pin);
        return true;
      });

  Future<bool> deletePin() => _queue.run(() async {
        await secrets.delete(slotKey('a'));
        await secrets.delete(slotKey('b'));
        if (await preferences.read(legacyPinKey) != null) {
          await preferences.remove(legacyPinKey);
        }
        // A partial deletion keeps an activation record and fails closed.
        await secrets.delete(activeKey);
        if (await secrets.read(activeKey) != null) {
          throw StateError('PIN deletion not verified');
        }
        return true;
      });

  Future<bool> isBiometricEnabled() => _queue.run(() async {
        const key = 'research.biometric.v2';
        var stored = await secrets.read(key);
        final old = await preferences.read('biometric_enabled');
        if (stored == null && old != null) {
          if (old != 'true' && old != 'false') {
            throw StateError('Invalid biometric setting');
          }
          await secrets.write(key, old);
          stored = await secrets.read(key);
          if (stored != old) {
            throw StateError('Biometric migration not verified');
          }
        }
        if (stored != null && stored != 'true' && stored != 'false') {
          throw StateError('Invalid biometric setting');
        }
        if (stored != null && old != null) {
          await preferences.remove('biometric_enabled');
        }
        return stored == 'true';
      });

  Future<void> setBiometricEnabled(bool enabled) => _queue.run(() async {
        await secrets.write('research.biometric.v2', '$enabled');
        if (await secrets.read('research.biometric.v2') != '$enabled') {
          throw StateError('Setting write not verified');
        }
        if (await preferences.read('biometric_enabled') != null) {
          await preferences.remove('biometric_enabled');
        }
      });
}
