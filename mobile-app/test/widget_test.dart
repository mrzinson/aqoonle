import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqoonle/features/chat/domain/chat_message.dart';
import 'package:aqoonle/features/chat/presentation/widgets/chat_input_bar.dart';
import 'package:aqoonle/features/chat/presentation/widgets/chat_message_item.dart';
import 'package:aqoonle/main.dart';
import 'package:aqoonle/shared/widgets/ios_buttons.dart';

// Valid 1x1 transparent PNG bytes for testing Image.memory rendering.
final Uint8List _samplePng = Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

void main() {
  testWidgets(
      'AqoonleApp renders Onboarding -> Sign Up / Login -> Chat, Books, and Past Exams cleanly',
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

    // 0. Onboarding screen
    expect(find.text('AI Study Tutor'), findsOneWidget);
    expect(find.text('Offline Book Reader'), findsOneWidget);
    expect(find.text('National Past Exams'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    // Go to Sign Up
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsWidgets);
    expect(find.text('Phone Number'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with WhatsApp'), findsOneWidget);

    // Switch between Phone Number and Email on Sign Up
    await tester.tap(find.text('Email'));
    await tester.pumpAndSettle();
    expect(find.text('+252'), findsNothing);
    await tester.tap(find.text('Phone Number'));
    await tester.pumpAndSettle();
    expect(find.text('+252'), findsOneWidget);

    // Switch to Log In screen, verify Phone/Email + Google/WhatsApp, then go back to Sign Up
    final loginLink =
        find.text('Already have an account? Log In', findRichText: true);
    await tester.ensureVisible(loginLink);
    await tester.tap(loginLink);
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with WhatsApp'), findsOneWidget);

    final signupLink =
        find.text("Don't have an account? Sign Up", findRichText: true);
    await tester.ensureVisible(signupLink);
    await tester.tap(signupLink);
    await tester.pumpAndSettle();

    // Complete Sign Up -> Curriculum -> Grade -> mandatory Age & Terms -> Chat
    final signupFields = find.byType(CupertinoTextField);
    await tester.enterText(signupFields.at(0), 'Amina Ali');
    await tester.enterText(signupFields.at(1), '615551234');
    await tester.enterText(signupFields.at(2), 'secret123');
    final signupBtn = find.widgetWithText(IosPrimaryButton, 'Create Account');
    await tester.ensureVisible(signupBtn);
    await tester.tap(signupBtn);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Curriculum -> Continue
    expect(find.text('Choose Your Curriculum'), findsOneWidget);
    await tester.tap(find.widgetWithText(IosPrimaryButton, 'Continue'));
    await tester.pumpAndSettle();

    // Grade -> Continue (leads to mandatory Age & Terms during signup)
    expect(find.text('Select Your Class'), findsOneWidget);
    await tester.tap(find.widgetWithText(IosPrimaryButton, 'Continue'));
    await tester.pumpAndSettle();

    // Mandatory Age & Terms page
    expect(find.text('One Last Step'), findsOneWidget);
    final completeBtn =
        find.widgetWithText(IosPrimaryButton, 'Complete Sign Up');
    expect(
      tester.widget<IosPrimaryButton>(completeBtn).onPressed,
      isNull,
    );

    // Enter age only -> still disabled until Terms checkbox is checked
    await tester.enterText(find.byType(CupertinoTextField), '18');
    await tester.pumpAndSettle();
    expect(
      tester.widget<IosPrimaryButton>(completeBtn).onPressed,
      isNull,
    );

    // Check Terms of Use checkbox -> Complete Sign Up becomes enabled
    await tester.tap(find.bySemanticsLabel('Agree to Terms of Use'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<IosPrimaryButton>(completeBtn).onPressed,
      isNotNull,
    );

    await tester.tap(completeBtn);
    await tester.pumpAndSettle();

    // 1. Open Books from overflow menu
    await tester.tap(find.byIcon(CupertinoIcons.ellipsis_vertical));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Books'));
    await tester.pumpAndSettle();

    expect(find.text('Books'), findsOneWidget);
    expect(find.text('Read'), findsNothing); // Read button removed
    expect(find.text('Aqoonle Curriculum'), findsNothing); // Cover text removed
    expect(
        find.byType(RawScrollbar), findsNothing); // Scrollbars hidden globally
    expect(find.byType(CupertinoScrollbar), findsNothing);
    expect(find.byIcon(CupertinoIcons.arrow_down_circle), findsOneWidget);

    // Phase 1: Class 1-6 removed; filter by Class 7 ('G7') -> shows upper primary subjects
    expect(find.text('G5'), findsNothing);
    await tester.tap(find.text('G7'));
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

    // Verify Chat '+' button opens Camera + Photos equal-height overflow boxes
    await tester.tap(find.byIcon(CupertinoIcons.plus));
    await tester.pumpAndSettle();
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Photos'), findsOneWidget);
    final cameraBox = find.ancestor(
      of: find.text('Camera'),
      matching: find.byType(GestureDetector),
    );
    final photosBox = find.ancestor(
      of: find.text('Photos'),
      matching: find.byType(GestureDetector),
    );
    expect(
      tester.getSize(cameraBox.first).height,
      equals(tester.getSize(photosBox.first).height),
    );
    await tester.tapAt(const Offset(200, 100)); // Dismiss overflow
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

  testWidgets('ChatMessageItem renders 1-5 image Telegram mosaics cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final count in [1, 2, 3, 4, 5]) {
      final msg = ChatMessageModel(
        id: 'm_$count',
        role: 'user',
        content: count == 5 ? 'Explain these 5 diagram photos' : '',
        images: List<Uint8List>.filled(count, _samplePng),
        createdAt: DateTime(2026, 12, 4),
      );

      await tester.pumpWidget(
        CupertinoApp(
          home: CupertinoPageScaffold(
            child: Center(
              child: ChatMessageItem(message: msg),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsNWidgets(count));
    }
    expect(find.text('Explain these 5 diagram photos'), findsOneWidget);
  });

  testWidgets(
      'ChatMessageItem formats AI headings, Textbooks Only notice, No-internet Resend, and locks Send while generating',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    var resent = false;
    final failedUserMsg = ChatMessageModel(
      id: 'u_fail',
      role: 'user',
      content: 'Waa maxay physics?',
      sendStatus: MessageSendStatus.failedNoInternet,
      createdAt: DateTime(2026, 12, 4),
    );
    final aiMsg = ChatMessageModel(
      id: 'a_ok',
      role: 'assistant',
      content:
          '## Physics\n### Qodobka 1\n- Waa barashada **tamarta** iyo dhaqdhaqaaqa.',
      textbooksOnlyApplied: true,
      createdAt: DateTime(2026, 12, 4),
    );

    var sentWhileGenerating = false;
    await tester.pumpWidget(
      ProviderScope(
        child: CupertinoApp(
          home: CupertinoPageScaffold(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    children: [
                      ChatMessageItem(
                        message: failedUserMsg,
                        onResend: () => resent = true,
                      ),
                      ChatMessageItem(message: aiMsg),
                    ],
                  ),
                ),
                ChatInputBar(
                  isGenerating: true,
                  onSend: (_, __) => sentWhileGenerating = true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('No internet'), findsOneWidget);
    expect(find.text('Resend'), findsOneWidget);
    await tester.tap(find.text('Resend'));
    expect(resent, isTrue);

    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('Qodobka 1'), findsOneWidget);
    expect(
      find.text('Textbooks Only is ON — tap the header above to turn it off.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(CupertinoTextField), 'Test lock');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump();
    expect(sentWhileGenerating, isFalse);
  });
}
