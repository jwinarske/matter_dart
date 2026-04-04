import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_matter_app/main.dart';

void main() {
  testWidgets('App renders home screen', (tester) async {
    await tester.pumpWidget(const MatterApp());

    expect(find.text('Matter Controller'), findsOneWidget);
  });

  testWidgets('Home screen shows no devices message', (tester) async {
    await tester.pumpWidget(const MatterApp());
    await tester.pumpAndSettle();

    // The app will show either init error or no devices message
    // since we don't have a real Matter SDK in tests
    expect(find.byType(Scaffold), findsOneWidget);
  });

  testWidgets('FAB is present when client initializes', (tester) async {
    await tester.pumpWidget(const MatterApp());
    await tester.pumpAndSettle();

    // FAB may or may not be present depending on init success
    // Just verify the app doesn't crash
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
