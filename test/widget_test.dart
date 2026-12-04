import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:med_research_assistant/features/auth/presentation/screens/lock_screen.dart';
import 'package:med_research_assistant/features/auth/providers/auth_provider.dart';
import 'helpers/unavailable_biometrics.dart';

void main() {
  testWidgets('Existing PIN opens the locked entry screen', (tester) async {
    SharedPreferences.setMockInitialValues({
      'encrypted_user_pin': 'synthetic unreadable PIN',
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(
            (ref) => AuthNotifier(localAuth: UnavailableBiometrics()),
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
