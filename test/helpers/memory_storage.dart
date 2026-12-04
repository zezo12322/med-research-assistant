import 'package:encrypt/encrypt.dart';
import 'package:med_research_assistant/core/storage/storage_adapters.dart';

class MemorySecrets implements SecretStore {
  final values = <String, String>{};
  bool unavailable = false;
  String? failWriteKey;
  String? wrongReadKey;
  @override
  Future<String?> read(String key) async {
    if (unavailable) throw StateError('Synthetic keystore unavailable');
    return key == wrongReadKey ? 'synthetic bad readback' : values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (unavailable || failWriteKey == key) {
      throw StateError('Synthetic secure write failed');
    }
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (unavailable) throw StateError('Synthetic secure delete failed');
    values.remove(key);
  }
}

class MemoryPreferences implements LegacyPreferences {
  MemoryPreferences([Map<String, String>? initial]) : values = {...?initial};
  final Map<String, String> values;
  bool failRemove = false;
  @override
  Future<Set<String>> keys() async => values.keys.toSet();
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> remove(String key) async {
    if (failRemove) throw StateError('Synthetic cleanup failed');
    values.remove(key);
  }
}

String legacyPin(String pin) =>
    Encrypter(AES(Key.fromUtf8('MedResearchAssistant_Key_2025_v1')))
        .encrypt(pin, iv: IV.fromUtf8('MedResearch_IV16'))
        .base64;
