import 'package:flutter_test/flutter_test.dart';
import 'package:med_research_assistant/core/storage/credential_store.dart';
import 'package:med_research_assistant/features/auth/providers/auth_provider.dart';
import 'helpers/memory_storage.dart';
import 'helpers/unavailable_biometrics.dart';

void main() {
  for (final pin in ['Ab!9', '١٢٣٤', 'legacy-long-passphrase']) {
    test(
        'preserves exact legacy credential $pin without imposing new PIN policy',
        () async {
      final secrets = MemorySecrets();
      final old = MemoryPreferences({'encrypted_user_pin': legacyPin(pin)});
      final store = CredentialStore(secrets, old);
      expect(await store.readPin(), pin);
      expect(old.values, isEmpty);
      final auth =
          AuthNotifier(localAuth: UnavailableBiometrics(), storage: store);
      await Future<void>.delayed(Duration.zero);
      expect(await auth.verifyPin(pin), isTrue);
      auth.dispose();
    });
  }
  test('new PIN validation never replaces an existing credential on failure',
      () async {
    final store = CredentialStore(MemorySecrets(), MemoryPreferences());
    await store.savePin('1234');
    await expectLater(store.savePin('abcd'), throwsArgumentError);
    expect(await store.readPin(), '1234');
  });
  test('migrates a real legacy PIN only after verified OS-store activation',
      () async {
    final old = MemoryPreferences({
      'encrypted_user_pin': legacyPin('1234'),
      'draft_other': 'synthetic untouched'
    });
    final secrets = MemorySecrets();
    final store = CredentialStore(secrets, old);
    expect(await store.readPin(), '1234');
    expect(old.values.containsKey('encrypted_user_pin'), isFalse);
    expect(old.values['draft_other'], 'synthetic untouched');
    expect(await CredentialStore(secrets, old).readPin(), '1234');
    expect(await store.savePin('567890'), isTrue);
    expect(await store.readPin(), '567890');
  });

  for (final failure in ['write', 'readback', 'activation']) {
    test('retains legacy PIN after $failure failure and retries safely',
        () async {
      final cipher = legacyPin('1234');
      final old = MemoryPreferences({'encrypted_user_pin': cipher});
      final secrets = MemorySecrets();
      if (failure == 'write') {
        secrets.failWriteKey = CredentialStore.slotKey('a');
      }
      if (failure == 'readback') {
        secrets.wrongReadKey = CredentialStore.slotKey('a');
      }
      if (failure == 'activation') {
        secrets.failWriteKey = CredentialStore.activeKey;
      }
      await expectLater(
          CredentialStore(secrets, old).readPin(), throwsA(isA<StateError>()));
      expect(old.values['encrypted_user_pin'], cipher);
      secrets.failWriteKey = null;
      secrets.wrongReadKey = null;
      expect(await CredentialStore(secrets, old).readPin(), '1234');
      expect(old.values.containsKey('encrypted_user_pin'), isFalse);
    });
  }

  test('cleanup interruption preserves the verified PIN and is restartable',
      () async {
    final old = MemoryPreferences({'encrypted_user_pin': legacyPin('1234')})
      ..failRemove = true;
    final secrets = MemorySecrets();
    await expectLater(
        CredentialStore(secrets, old).readPin(), throwsStateError);
    expect(secrets.values[CredentialStore.activeKey], 'a');
    expect(old.values.containsKey('encrypted_user_pin'), isTrue);
    old.failRemove = false;
    expect(await CredentialStore(secrets, old).readPin(), '1234');
  });

  test('unreadable legacy data is retained and never becomes PIN setup',
      () async {
    final old = MemoryPreferences(
        {'encrypted_user_pin': 'invalid synthetic ciphertext'});
    final secrets = MemorySecrets();
    final store = CredentialStore(secrets, old);
    await expectLater(store.hasPin(), throwsStateError);
    expect(old.values['encrypted_user_pin'], 'invalid synthetic ciphertext');
    expect(secrets.values, isEmpty);
    final auth =
        AuthNotifier(localAuth: UnavailableBiometrics(), storage: store);
    await Future<void>.delayed(Duration.zero);
    expect(auth.state.storageUnavailable, isTrue);
    expect(auth.state.isAuthenticated, isFalse);
    auth.dispose();
  });

  test('keystore unavailable never falls back to bundled-key authentication',
      () async {
    final old = MemoryPreferences({'encrypted_user_pin': legacyPin('1234')});
    final secrets = MemorySecrets()..unavailable = true;
    await expectLater(
        CredentialStore(secrets, old).readPin(), throwsStateError);
    expect(old.values.containsKey('encrypted_user_pin'), isTrue);
  });

  test('failed replacement activation retains the previous active PIN',
      () async {
    final secrets = MemorySecrets();
    final old = MemoryPreferences();
    final store = CredentialStore(secrets, old);
    await store.savePin('1234');
    secrets.failWriteKey = CredentialStore.activeKey;
    await expectLater(store.savePin('5678'), throwsStateError);
    secrets.failWriteKey = null;
    expect(await CredentialStore(secrets, old).readPin(), '1234');
  });

  test('invalid active slot does not permit an empty PIN reset', () async {
    final secrets = MemorySecrets()..values[CredentialStore.activeKey] = 'a';
    await expectLater(CredentialStore(secrets, MemoryPreferences()).hasPin(),
        throwsStateError);
  });

  test('biometric preferences migrate and unrelated values are retained',
      () async {
    final old =
        MemoryPreferences({'biometric_enabled': 'true', 'theme': 'light'});
    final store = CredentialStore(MemorySecrets(), old);
    expect(await store.isBiometricEnabled(), isTrue);
    expect(old.values, {'theme': 'light'});
    await store.setBiometricEnabled(false);
    expect(await store.isBiometricEnabled(), isFalse);
  });
}
