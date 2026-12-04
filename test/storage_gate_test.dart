import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:med_research_assistant/core/database/storage_gate.dart';

void main() {
  testWidgets('a failed migration blocks the app and can be retried',
      (tester) async {
    var attempts = 0;
    await tester.pumpWidget(StorageGate(
      initialize: () async {
        if (attempts++ == 0) throw StateError('synthetic failure');
      },
      child: const MaterialApp(home: Text('Ready')),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Ready'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Ready'), findsOneWidget);
  });
}
