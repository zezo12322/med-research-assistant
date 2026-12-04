import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:med_research_assistant/core/storage/secure_storage_service.dart';
import 'package:med_research_assistant/features/auth/providers/auth_provider.dart';
import 'helpers/unavailable_biometrics.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('an unreadable PIN is retained rather than silently reset', () async {
    SharedPreferences.setMockInitialValues({
      'encrypted_user_pin': 'invalid synthetic ciphertext',
      'draft_synthetic': 'synthetic draft',
    });

    expect(await SecureStorageService.readPin(), isNull);
    expect(await SecureStorageService.hasPin(), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(
        prefs.getString('encrypted_user_pin'), 'invalid synthetic ciphertext');
    expect(prefs.getString('draft_synthetic'), 'synthetic draft');
  });

  test('an absent PIN remains absent', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await SecureStorageService.readPin(), isNull);
    expect(await SecureStorageService.hasPin(), isFalse);
  });

  test('legacy PIN save and read remain compatible', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await SecureStorageService.savePin('1234'), isTrue);
    expect(await SecureStorageService.readPin(), '1234');
  });

  test('failed PIN replacement retains the previous credential', () async {
    SharedPreferences.setMockInitialValues({
      'encrypted_user_pin': 'synthetic previous credential',
    });
    final auth = AuthNotifier(
      localAuth: UnavailableBiometrics(),
      savePin: (_) async => false,
    );
    // Let plugin availability checks finish; no biometric hardware is required.
    await Future<void>.delayed(Duration.zero);
    try {
      // Inject a failed save rather than depending on the encryption algorithm.
      expect(await auth.setPin('5678'), isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('encrypted_user_pin'),
          'synthetic previous credential');
    } finally {
      auth.dispose();
    }
  });
}
