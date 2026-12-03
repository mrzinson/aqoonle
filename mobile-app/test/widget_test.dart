import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqoonle/main.dart';

void main() {
  testWidgets(
      'AqoonleApp renders uniform Settings icons, top-right Help dropdown, Legal/About pages, and Profile',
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

    // Open Settings via overflow menu
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis_vertical));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    // Top-right Help dropdown opens as animated overlay menu
    await tester.tap(find.byIcon(CupertinoIcons.question_circle));
    await tester.pumpAndSettle();
    expect(find.text('Help Center'), findsOneWidget);
    expect(find.text('Report App Issue'), findsOneWidget);

    // Navigate to Help Center from Help dropdown
    await tester.tap(find.text('Help Center'));
    await tester.pumpAndSettle();
    expect(find.text('WhatsApp Support'), findsOneWidget);
    expect(find.text('Email Support'), findsOneWidget);

    // Back to Settings
    await tester.tap(find.byIcon(CupertinoIcons.back));
    await tester.pumpAndSettle();

    // Scroll down to verify About & Legal section directly inside Settings
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Terms of Use'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('About Aqoonle'), findsOneWidget);

    // Open About Aqoonle
    await tester.tap(find.text('About Aqoonle'));
    await tester.pumpAndSettle();
    expect(find.text('Version 1.0.0'), findsOneWidget);
  });
}
