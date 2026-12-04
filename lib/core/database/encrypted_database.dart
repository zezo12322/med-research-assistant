import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:isar/isar.dart';
import '../storage/data_cipher.dart';
import '../storage/storage_adapters.dart';
import 'legacy_research_source.dart';
import 'research_snapshot.dart';
import 'secure_payload.dart';

/// Isar provides durable transactions; only an AES-GCM envelope reaches disk.
class EncryptedDatabase {
  EncryptedDatabase._(this._isar, this._cipher, this._state);
  static const name = 'research_encrypted_v1';
  static const initializedKey = 'research.database.initialized.v1';
  final Isar _isar;
  final DataCipher _cipher;
  Map<String, dynamic> _state;
  final _queue = StorageQueue();
  final _changes = StreamController<void>.broadcast(sync: true);
  bool _closed = false;
  static Map<String, dynamic> _copy(Map<String, dynamic> data) =>
      jsonDecode(jsonEncode(data)) as Map<String, dynamic>;

  static Future<EncryptedDatabase> open(
      {required String directory,
      required SecretStore secrets,
      required LegacyResearchSource legacy,
      Future<void> Function(String phase)? migrationHook}) async {
    final exists = await File('$directory/$name.isar').exists();
    final initialized = await secrets.read(initializedKey);
    if (initialized != null && initialized != 'true') {
      throw StateError('Invalid database activation record');
    }
    if (initialized == 'true' && !exists) {
      throw StateError('Encrypted database missing; automatic reset refused');
    }
    final cipher = await DataCipher.load(secrets, encryptedFileExists: exists);
    Isar? db;
    try {
      db = await Isar.open([SecurePayloadSchema],
          directory: directory,
          name: name,
          inspector: false,
          relaxedDurability: false);
      var payload = await db.securePayloads.get(1);
      Map<String, dynamic> data;
      if (payload == null) {
        if (initialized == 'true') {
          throw StateError('Encrypted data missing; automatic reset refused');
        }
        data = await legacy.snapshot();
        validateSnapshot(data);
        await migrationHook?.call('beforeCommit');
        payload = SecurePayload()..envelope = await cipher.seal(data);
        await db.writeTxn(() => db!.securePayloads.put(payload!));
        await migrationHook?.call('afterCommit');
        // Verify a genuine close/reopen, not just the in-memory source map.
        await db.close();
        db = await Isar.open([SecurePayloadSchema],
            directory: directory,
            name: name,
            inspector: false,
            relaxedDurability: false);
        final verified =
            await cipher.open((await db.securePayloads.get(1))!.envelope);
        if (jsonEncode(verified) != jsonEncode(data)) {
          throw StateError('Migration verification failed');
        }
      } else {
        data = await cipher.open(payload.envelope);
      }
      validateSnapshot(data);
      final marker = Map<String, dynamic>.from(data['migration'] as Map);
      await migrationHook?.call('beforeCleanup');
      await secrets.write(initializedKey, 'true');
      if (await secrets.read(initializedKey) != 'true') {
        throw StateError('Database activation not verified');
      }
      await legacy.cleanup(marker);
      return EncryptedDatabase._(db, cipher, data);
    } catch (_) {
      if (db != null && db.isOpen) await db.close();
      rethrow;
    }
  }

  Map<String, dynamic> snapshot() {
    if (_closed) throw StateError('Database closed');
    return _copy(_state);
  }

  Future<T> transact<T>(T Function(Map<String, dynamic>) update) =>
      _queue.run(() async {
        if (_closed) throw StateError('Database closed');
        final next = _copy(_state);
        final result = update(next);
        validateSnapshot(next);
        final payload = SecurePayload()..envelope = await _cipher.seal(next);
        await _isar.writeTxn(() => _isar.securePayloads.put(payload));
        // A failed commit never publishes the new in-memory state.
        _state = next;
        _changes.add(null);
        return result;
      });

  Stream<Map<String, dynamic>> watch() => Stream.multi((controller) {
        final subscription = _changes.stream.listen(
            (_) => controller.add(snapshot()),
            onDone: controller.close);
        controller.onCancel = subscription.cancel;
        controller.add(snapshot());
      });

  Future<Map<String, dynamic>?> readDraft(String projectId) async {
    final value = (snapshot()['drafts'] as Map)[projectId];
    return value == null ? null : Map<String, dynamic>.from(value as Map);
  }

  Future<void> saveDraft(String projectId, Map<String, dynamic> draft) =>
      transact<void>((state) {
        (state['drafts'] as Map)[projectId] = jsonDecode(jsonEncode(draft));
      });
  Future<void> deleteDraft(String projectId) => transact<void>((state) {
        (state['drafts'] as Map).remove(projectId);
      });
  Future<void> close() => _queue.run(() async {
        if (!_closed) {
          _closed = true;
          await _changes.close();
          await _isar.close();
        }
      });
}
