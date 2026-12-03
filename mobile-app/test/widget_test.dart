import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqoonle/main.dart';

void main() {
  testWidgets(
      'AqoonleApp renders clean AI message with Copy, Like, Dislike and feedback sheet',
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

    expect(find.byIcon(CupertinoIcons.plus_bubble), findsOneWidget);

    // Send a message
    await tester.enterText(
      find.byType(CupertinoTextField),
      'Maxaa lagu yaqaannaa unugga?',
    );
    await tester.pump();
    await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    // No internet disclaimer or Aqoonle AI bubble header
    expect(find.textContaining('internetka'), findsNothing);
    expect(find.text('Internetka'), findsNothing);

    // Copy, Like, Dislike action buttons exist
    expect(find.byIcon(CupertinoIcons.doc_on_doc), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.hand_thumbsup), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.hand_thumbsdown), findsOneWidget);

    // Tap Dislike -> opens feedback bottom popup sheet
    await tester.tap(find.byIcon(CupertinoIcons.hand_thumbsdown));
    await tester.pumpAndSettle();
    expect(find.text('Maxaa qaldamay?'), findsOneWidget);
    expect(find.text('Dir Feedback'), findsOneWidget);

    await tester.tap(find.text('Dir Feedback'));
    await tester.pumpAndSettle();
    expect(find.byIcon(CupertinoIcons.hand_thumbsdown_fill), findsOneWidget);
  });
}
