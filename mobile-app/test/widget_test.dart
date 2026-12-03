import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqoonle/main.dart';

void main() {
  testWidgets(
      'AqoonleApp renders Books (2-line filters, cover cards, Downloaded) and Past Exams (Report, clean cards)',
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

    // 1. Open Books from overflow menu
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis_vertical));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Books'));
    await tester.pumpAndSettle();

    expect(find.text('Books'), findsOneWidget);
    expect(find.text('Read'), findsNothing); // Read button removed
    expect(find.byIcon(CupertinoIcons.arrow_down_circle), findsOneWidget);

    // Filter by Grade 5 (1-8 primary) -> shows primary subjects like Science
    await tester.tap(find.text('G5'));
    await tester.pumpAndSettle();
    expect(find.text('Science'), findsOneWidget);

    // Open Downloaded page
    await tester.tap(find.byIcon(CupertinoIcons.arrow_down_circle));
    await tester.pumpAndSettle();
    expect(find.text('Downloaded'), findsOneWidget);

    // Back to Books, then back to Chat
    await tester.tap(find.byIcon(CupertinoIcons.back));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.back));
    await tester.pumpAndSettle();

    // 2. Open Past Exams from overflow menu
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis_vertical));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Past Exams'));
    await tester.pumpAndSettle();

    expect(find.text('Past Exams'), findsOneWidget);
    expect(find.text('Somaliland National Exam'), findsWidgets);
    expect(find.text('Biology · 2024'), findsOneWidget);
    expect(find.textContaining('50 questions'), findsNothing);
    expect(find.textContaining('60 min'), findsNothing);
    expect(find.byIcon(CupertinoIcons.checkmark_seal_fill), findsNothing);

    // Tap Report icon in Past Exams header
    await tester.tap(find.byIcon(CupertinoIcons.exclamationmark_bubble));
    await tester.pumpAndSettle();
    expect(find.text('Report Exam Issue'), findsOneWidget);
  });
}
