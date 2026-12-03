import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqoonle/main.dart';

void main() {
  testWidgets('AqoonleApp shows centered welcome card and sends a message', (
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
