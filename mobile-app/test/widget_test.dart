import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqoonle/main.dart';

void main() {
  testWidgets(
      'AqoonleApp renders compact welcome card, overflow menu, and sends messages',
      (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: AqoonleApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aqoonle AI'), findsOneWidget);
    expect(find.textContaining('Ku soo dhowaw'), findsOneWidget);

    // Open overflow menu via three-dots icon
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis_vertical));
    await tester.pumpAndSettle();
    expect(find.text('Isticmaalka Maanta'), findsOneWidget);
    expect(find.text('68%'), findsOneWidget);

    // Close menu by tapping backdrop
    await tester.tapAt(const Offset(20, 200));
    await tester.pumpAndSettle();

    // Send a message
    await tester.enterText(
        find.byType(CupertinoTextField), 'Maxaa lagu yaqaannaa unugga?');
    await tester.pump();
    await tester.tap(find.byIcon(CupertinoIcons.arrow_up));
    await tester.pump();

    expect(find.text('Maxaa lagu yaqaannaa unugga?'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(
        find.textContaining('Su\'aashaadu waxay si toos ah'), findsOneWidget);
  });
}
