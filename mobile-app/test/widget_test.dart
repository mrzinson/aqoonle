import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqoonle/main.dart';

void main() {
  testWidgets(
      'AqoonleApp renders compact welcome card, overflow menu, toggle sheet, and swipe sidebar',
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

    expect(find.text('Aqoonle AI'), findsOneWidget);
    expect(find.textContaining('Ku soo dhowaw'), findsOneWidget);

    // Open overflow menu via three-dots icon
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis_vertical));
    await tester.pumpAndSettle();
    expect(find.text('Isticmaalka Maanta'), findsOneWidget);
    expect(find.text('68%'), findsOneWidget);

    // Open Toggle Sheet from inside overflow menu and verify switch defaults to ON (true)
    await tester.tap(find.text('Habaynta AI-ga & Maaddada'));
    await tester.pumpAndSettle();
    expect(find.text('Buugaagta Manhajka oo Qura'), findsOneWidget);
    final switchWidget =
        tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch));
    expect(switchWidget.value, isTrue);

    // Close toggle sheet
    await tester.tap(find.text('Xir'));
    await tester.pumpAndSettle();

    // Swipe right to open glossy dark sidebar
    await tester.drag(find.byType(CupertinoPageScaffold), const Offset(250, 0));
    await tester.pumpAndSettle();
    expect(find.text('Wadahadal Cusub'), findsOneWidget);

    // Swipe left to close sidebar
    await tester.drag(
        find.byType(CupertinoPageScaffold), const Offset(-250, 0));
    await tester.pumpAndSettle();
    expect(find.text('Wadahadal Cusub'), findsNothing);
  });
}
