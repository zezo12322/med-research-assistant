import 'storage_adapters.dart';

/// Keeps an evaluation build's keys separate from the normal app's keys.
class ScopedSecretStore implements SecretStore {
  ScopedSecretStore(this.delegate, this.prefix) {
    if (prefix.isEmpty) {
      throw ArgumentError('A nonempty storage prefix is required');
    }
  }
  final SecretStore delegate;
  final String prefix;
  @override
  Future<String?> read(String key) => delegate.read('$prefix$key');
  @override
  Future<void> write(String key, String value) =>
      delegate.write('$prefix$key', value);
  @override
  Future<void> delete(String key) => delegate.delete('$prefix$key');
}

class ScopedLegacyPreferences implements LegacyPreferences {
  ScopedLegacyPreferences(this.delegate, this.prefix) {
    if (prefix.isEmpty) {
      throw ArgumentError('A nonempty preference prefix is required');
    }
  }
  final LegacyPreferences delegate;
  final String prefix;
  @override
  Future<Set<String>> keys() async => (await delegate.keys())
      .where((key) => key.startsWith(prefix))
      .map((key) => key.substring(prefix.length))
      .toSet();
  @override
  Future<String?> read(String key) => delegate.read('$prefix$key');
  @override
  Future<void> remove(String key) => delegate.remove('$prefix$key');
}

/// Pilot mode never reads or imports the installation's ordinary preferences.
class EmptyLegacyPreferences implements LegacyPreferences {
  const EmptyLegacyPreferences();
  @override
  Future<Set<String>> keys() async => {};
  @override
  Future<String?> read(String key) async => null;
  @override
  Future<void> remove(String key) async {}
}
