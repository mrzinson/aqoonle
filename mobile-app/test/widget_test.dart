import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqoonle/main.dart';

void main() {
  testWidgets(
      'AqoonleApp defaults to English, supports overflow language toggle, Settings + Help, and Profile',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const ProviderScope(
        child: AqoonleApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Default English UI
    expect(find.textContaining('Welcome back'), findsOneWidget);

    // Overflow menu has Language switcher + Settings link
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis_vertical));
    await tester.pumpAndSettle();
    expect(find.text('App Language: English'), findsOneWidget);

    // Toggle language to Somali and back to English
    await tester.tap(find.text('App Language: English'));
    await tester.pumpAndSettle();
    expect(find.text('Luuqadda App-ka: Somali'), findsOneWidget);
    await tester.tap(find.text('Luuqadda App-ka: Somali'));
    await tester.pumpAndSettle();
    expect(find.text('App Language: English'), findsOneWidget);

    // Open Settings screen
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('General'), findsOneWidget);
    expect(find.text('Billing & Plan'), findsOneWidget);
    expect(find.text('Usage & Limits'), findsOneWidget);
    expect(find.text('History & Data'), findsOneWidget);
    expect(find.text('Storage'), findsOneWidget);

    // Open Help sheet from Settings header
    await tester.tap(find.byIcon(CupertinoIcons.question_circle));
    await tester.pumpAndSettle();
    expect(find.text('Help & Support'), findsOneWidget);
    expect(find.text('WhatsApp Support'), findsOneWidget);
    expect(find.text('Email Support'), findsOneWidget);
    await tester.tap(find.text('WhatsApp Support'));
    await tester.pumpAndSettle();

    // Search settings
    await tester.enterText(find.byType(CupertinoSearchTextField), 'History');
    await tester.pumpAndSettle();
    expect(find.text('History & Data'), findsOneWidget);
    expect(find.text('Billing & Plan'), findsNothing);

    // Open History & Data and verify Improve toggle + Clear + Delete Account
    await tester.tap(find.text('History & Data'));
    await tester.pumpAndSettle();
    expect(find.text('Improve Aqoonle for everyone'), findsOneWidget);
    expect(find.text('Clear Chat History'), findsOneWidget);
    expect(find.text('Delete Account'), findsOneWidget);

    // Go back to Settings, clear search, and tap Profile card
    await tester.tap(find.byIcon(CupertinoIcons.back));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoSearchTextField), '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Student'));
    await tester.pumpAndSettle();
    expect(find.text('Change Curriculum'), findsOneWidget);
    expect(find.text('Change Grade'), findsOneWidget);
    expect(find.text('Sign Out'), findsOneWidget);
  });
}
