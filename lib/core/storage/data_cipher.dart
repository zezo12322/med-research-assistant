import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'storage_adapters.dart';

class DataCipher {
  DataCipher(this.key);
  final SecretKey key;
  static final algorithm = AesGcm.with256bits();
  static const keyName = 'research.database.key.v1';
  static final _keyQueue = StorageQueue();
  static final _aad = utf8.encode('med-research-assistant:database:v1');

  static Future<DataCipher> load(SecretStore secrets,
          {required bool encryptedFileExists}) =>
      _keyQueue.run(() async {
        var encoded = await secrets.read(keyName);
        if (encoded == null) {
          if (encryptedFileExists) {
            throw StateError(
                'Database key missing; existing data will not be replaced');
          }
          encoded = base64Encode(
              await (await algorithm.newSecretKey()).extractBytes());
          await secrets.write(keyName, encoded);
          if (await secrets.read(keyName) != encoded) {
            throw StateError('Database key write not verified');
          }
        }
        final bytes = base64Decode(encoded);
        if (bytes.length != 32) throw StateError('Invalid database key');
        return DataCipher(SecretKey(bytes));
      });

  Future<String> seal(Map<String, dynamic> data) async {
    final box = await algorithm.encrypt(utf8.encode(jsonEncode(data)),
        secretKey: key, aad: _aad);
    return jsonEncode({
      'version': 1,
      'nonce': base64Encode(box.nonce),
      'ciphertext': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes)
    });
  }

  Future<Map<String, dynamic>> open(String envelope) async {
    final data = jsonDecode(envelope) as Map<String, dynamic>;
    if (data['version'] != 1) {
      throw StateError('Unsupported encrypted database version');
    }
    final nonce = base64Decode(data['nonce'] as String);
    final mac = base64Decode(data['mac'] as String);
    if (nonce.length != 12 || mac.length != 16) {
      throw StateError('Invalid encrypted database envelope');
    }
    final bytes = await algorithm.decrypt(
        SecretBox(base64Decode(data['ciphertext'] as String),
            nonce: nonce, mac: Mac(mac)),
        secretKey: key,
        aad: _aad);
    return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
  }
}
