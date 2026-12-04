import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_research_assistant/core/storage/credential_store.dart';

import 'package:med_research_assistant/features/auth/presentation/screens/lock_screen.dart';
import 'package:med_research_assistant/features/auth/providers/auth_provider.dart';
import 'helpers/unavailable_biometrics.dart';
import 'helpers/memory_storage.dart';

void main() {
  testWidgets('unavailable secure storage cannot become PIN setup',
      (tester) async {
    final secrets = MemorySecrets()..unavailable = true;
    final storage = CredentialStore(
        secrets, MemoryPreferences({'encrypted_user_pin': legacyPin('1234')}));
    await tester.pumpWidget(ProviderScope(overrides: [
      authProvider.overrideWith((ref) =>
          AuthNotifier(localAuth: UnavailableBiometrics(), storage: storage))
    ], child: const MaterialApp(home: LockScreen())));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Existing PIN opens the locked entry screen', (tester) async {
    final storage = CredentialStore(MemorySecrets(),
        MemoryPreferences({'encrypted_user_pin': legacyPin('1234')}));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(
            (ref) => AuthNotifier(
                localAuth: UnavailableBiometrics(), storage: storage),
          ),
        ],
        child: const MaterialApp(home: LockScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
