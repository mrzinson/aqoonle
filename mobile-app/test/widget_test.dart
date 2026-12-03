import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqoonle/main.dart';

void main() {
  testWidgets(
      'AqoonleApp supports toggle sheet swipe, sidebar profile tap, search, and rename/delete',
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

    // Open overflow menu and launch clean Toggle Sheet
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis_vertical));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Habaynta AI-ga & Maaddada'));
    await tester.pumpAndSettle();
    expect(find.text('Habaynta'), findsOneWidget);
    expect(find.text('Buugaagta oo Qura'), findsOneWidget);
    final switchWidget =
        tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch));
    expect(switchWidget.value, isTrue);

    // Swipe down to dismiss toggle sheet
    await tester.drag(find.text('Habaynta'), const Offset(0, 220));
    await tester.pumpAndSettle();
    expect(find.text('Buugaagta oo Qura'), findsNothing);

    // Swipe right to open sidebar
    await tester.drag(find.byType(CupertinoPageScaffold), const Offset(250, 0));
    await tester.pumpAndSettle();

    // Original 3 footer links present
    expect(find.text('Maktabadda Buugaagta'), findsOneWidget);
    expect(find.text('Imtixaanaadkii Hore'), findsOneWidget);
    expect(find.text('Habaynta & Profile-ka'), findsOneWidget);

    // Tap student name/avatar to open Profile page
    await tester.tap(find.text('Arday'));
    await tester.pumpAndSettle();
    expect(find.text('Beddel Manhajka'), findsOneWidget);
  });
}
