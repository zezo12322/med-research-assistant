import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:med_research_assistant/core/storage/credential_store.dart';
import 'package:med_research_assistant/features/auth/providers/auth_provider.dart';
import 'package:med_research_assistant/main.dart';
import 'package:med_research_assistant/pilot_main.dart';
import 'helpers/memory_storage.dart';
import 'helpers/unavailable_biometrics.dart';

void main() {
  testWidgets('pilot starts with a clear synthetic-data acknowledgement',
      (tester) async {
    var accepted = false;
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: PilotWelcome(onContinue: () {
      accepted = true;
    }))));
    expect(find.textContaining('Do not enter names'), findsOneWidget);
    await tester.tap(find.text('Continue with synthetic data'));
    expect(accepted, isTrue);
  });
  testWidgets('pilot lock screen works without fetching fonts', (tester) async {
    final original = GoogleFonts.config.allowRuntimeFetching;
    GoogleFonts.config.allowRuntimeFetching = false;
    addTearDown(() {
      GoogleFonts.config.allowRuntimeFetching = original;
    });
    final storage = CredentialStore(MemorySecrets(), MemoryPreferences());
    await storage.savePin('2468');
    await tester.pumpWidget(ProviderScope(overrides: [
      authProvider.overrideWith((ref) =>
          AuthNotifier(storage: storage, localAuth: UnavailableBiometrics()))
    ], child: const MedResearchApp(syntheticPilot: true)));
    await tester.pumpAndSettle();
    expect(find.byType(Banner), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
