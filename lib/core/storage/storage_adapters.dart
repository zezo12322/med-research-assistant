import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class PlatformSecretStore implements SecretStore {
  const PlatformSecretStore();
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions:
        IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device),
    mOptions:
        MacOsOptions(accessibility: KeychainAccessibility.unlocked_this_device),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);
  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

abstract class LegacyPreferences {
  Future<Set<String>> keys();
  Future<String?> read(String key);
  Future<void> remove(String key);
}

class SharedLegacyPreferences implements LegacyPreferences {
  @override
  Future<Set<String>> keys() async =>
      (await SharedPreferences.getInstance()).getKeys();
  @override
  Future<String?> read(String key) async =>
      (await SharedPreferences.getInstance()).get(key)?.toString();
  @override
  Future<void> remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(key) || prefs.containsKey(key)) {
      throw StateError('Legacy cleanup was not confirmed');
    }
  }
}

/// Serialises mutations without leaving the queue poisoned by a failed write.
class StorageQueue {
  Future<void> _tail = Future<void>.value();
  Future<T> run<T>(Future<T> Function() operation) {
    final result = _tail.then((_) => operation());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }
}
