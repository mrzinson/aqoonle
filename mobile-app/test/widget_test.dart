import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqoonle/main.dart';

void main() {
  testWidgets('AqoonleApp renders ChatScreen as home',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: AqoonleApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aqoonle AI'), findsWidgets);
  });
}
