import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:busy_bee/main.dart';

void main() {
  testWidgets('Welcome screen shows title and CTA', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));

    expect(find.text('Busy Bee'), findsOneWidget);
    expect(find.text("Let's get started"), findsOneWidget);
  });
}
