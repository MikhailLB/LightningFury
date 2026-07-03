import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lightningfury/theme.dart';

void main() {
  testWidgets('App theme builds', (WidgetTester tester) async {
    // The full shell wires platform services (Firebase, secure storage,
    // AppsFlyer) that aren't available under the widget tester, so this
    // smoke test just verifies the theme + a MaterialApp render.
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(body: SizedBox.shrink()),
      ),
    );
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
