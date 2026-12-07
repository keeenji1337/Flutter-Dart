import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_vsk2/screens/about_page.dart';
import 'package:flutter_application_vsk2/utils/dart_examples.dart';

void main() {
  test('Dart helper functions work correctly', () {
    expect(isPrime(17), true);
    expect(isPrime(15), false);
    expect(factorial(5), 120);
    expect(findMax([3, 18, 7, 2]), 18);
    expect(isLeapYear(2024), true);
    expect(isLeapYear(2100), false);
  });

  testWidgets('AboutPage toggles text when tapping the cat image',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: AboutPage()));

    expect(find.text('Это котик'), findsNothing);
    expect(find.text('GitHub'), findsOneWidget);
    expect(find.text('Сайт СмолГУ'), findsOneWidget);

    await tester.tap(find.byType(Image));
    await tester.pump();

    expect(find.text('Это котик'), findsOneWidget);

    await tester.tap(find.byType(Image));
    await tester.pump();

    expect(find.text('Это котик'), findsNothing);
  });
}
