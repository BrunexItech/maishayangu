import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maisha_yangu/main.dart';

void main() {
  testWidgets('App starts on the language-choice screen (§4.1: first onboarding screen)', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaishaYanguApp()));
    await tester.pumpAndSettle();

    expect(find.text('English'), findsOneWidget);
    expect(find.text('Kiswahili'), findsOneWidget);
  });

  testWidgets('Choosing a language and continuing reaches the welcome screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaishaYanguApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kiswahili'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Endelea')); // "Continue" in Kiswahili
    await tester.pumpAndSettle();

    expect(find.text('Karibu Maisha Yangu'), findsOneWidget);
  });
}
