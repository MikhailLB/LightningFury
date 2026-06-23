import 'package:flutter_test/flutter_test.dart';

import 'package:lightningfury/main.dart';

void main() {
  testWidgets('App builds without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const LightningFuryApp());
    expect(find.byType(LightningFuryApp), findsOneWidget);
  });
}
