import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:maisha_yangu/main.dart';

/// The landing screen precaches its images behind a CircularProgressIndicator
/// (an indefinitely-animating widget) before showing real content — that
/// means `pumpAndSettle()` can never be used right after launch, since an
/// indeterminate spinner always has another frame pending and pumpAndSettle
/// would wait forever. A couple of bounded `pump()` calls is enough for the
/// (near-instant, test-bundle) precache future to resolve instead.
Future<void> _pumpPastLandingSpinner(WidgetTester tester) async {
  // precacheImage's actual decode work needs real timers/IO, not the fake
  // clock tester.pump(duration) advances — runAsync lets that real async
  // work actually complete between pumps instead of hanging indefinitely.
  await tester.pump();
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    if (find.text('Sign In').evaluate().isNotEmpty) return;
  }
}

void main() {
  testWidgets('App starts on the landing screen (§4.1: first screen for a signed-out user)', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaishaYanguApp()));
    await _pumpPastLandingSpinner(tester);

    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
  });

  testWidgets('Tapping Sign In reaches the email/password sign-in screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaishaYanguApp()));
    await _pumpPastLandingSpinner(tester);

    await tester.ensureVisible(find.text('Sign In'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });

  testWidgets('The language toggle on the landing screen switches to Kiswahili', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaishaYanguApp()));
    await _pumpPastLandingSpinner(tester);

    await tester.tap(find.byIcon(Icons.language_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Ingia'), findsOneWidget); // "Sign In" in Kiswahili
  });
}
