import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqoonle/main.dart';

void main() {
  testWidgets(
      'AqoonleApp renders sidebar search, explore, and long-press rename/delete menu',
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

    // Swipe right to open sidebar
    await tester.drag(find.byType(CupertinoPageScaffold), const Offset(250, 0));
    await tester.pumpAndSettle();

    expect(find.text('Wadahadal Cusub'), findsOneWidget);
    expect(find.text('Raadi Wadahadal'), findsOneWidget);
    expect(find.text('Sahami (Explore)'), findsOneWidget);

    // Test live search filtering
    await tester.tap(find.text('Raadi Wadahadal'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoSearchTextField), 'Newton');
    await tester.pumpAndSettle();
    expect(find.text('Formula-yada Newton ee Dhaqdhaqaaqa'), findsOneWidget);
    expect(find.text('Sidee wadnuhu dhiigga u wareejiyaa?'), findsNothing);

    // Clear search
    await tester.tap(find.text('Raadi Wadahadal'));
    await tester.pumpAndSettle();

    // Long-press a thread to open Rename / Delete overflow menu
    await tester.longPress(find.text('Formula-yada Newton ee Dhaqdhaqaaqa'));
    await tester.pumpAndSettle();
    expect(find.text('Magaca Beddel (Rename)'), findsOneWidget);
    expect(find.text('Tirtir (Delete)'), findsOneWidget);

    // Delete that thread
    await tester.tap(find.text('Tirtir (Delete)'));
    await tester.pumpAndSettle();
    expect(find.text('Formula-yada Newton ee Dhaqdhaqaaqa'), findsNothing);
  });
}
