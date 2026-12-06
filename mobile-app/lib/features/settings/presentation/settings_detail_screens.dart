import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/auth_api_service.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../../chat/data/chat_api_service.dart';

/// Shared scaffold wrapper for Settings sub-pages using Aqoonle's floating iOS header.
class _SettingsSubScaffold extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSubScaffold({
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.s16,
                72,
                AppSpacing.s16,
                AppSpacing.s40,
              ),
              children: children,
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IosFloatingHeader(
              leading: IosGlassCircleButton(
                icon: CupertinoIcons.back,
                semanticLabel: 'Back',
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: title,
            ),
          ),
        ],
      ),
    );
  }
}

/// 1. General Settings (App Language, Appearance, Haptic Feedback)
class GeneralSettingsScreen extends ConsumerWidget {
  const GeneralSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);
    final accent = AppColors.primary(context);

    final themeModeLabel = student.brightnessOverride == null
        ? 'System'
        : (student.brightnessOverride == Brightness.dark ? 'Dark' : 'Light');

    return _SettingsSubScaffold(
      title: 'General',
      children: [
        IosGroupedSection(
          header: 'LANGUAGE & APPEARANCE',
          children: [
            _ChoiceRow(
              label: 'App Language',
              value: student.language == 'so' ? 'Af-Soomaali' : 'English',
              onTap: () {
                showCupertinoModalPopup<void>(
                  context: context,
                  builder: (ctx) => CupertinoActionSheet(
                    title: const Text('App Language'),
                    actions: [
                      CupertinoActionSheetAction(
                        onPressed: () {
                          notifier.setLanguage('en');
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('English (Default)'),
                      ),
                      CupertinoActionSheetAction(
                        onPressed: () {
                          notifier.setLanguage('so');
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('Af-Soomaali'),
                      ),
                    ],
                    cancelButton: CupertinoActionSheetAction(
                      isDefaultAction: true,
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                );
              },
            ),
            _ChoiceRow(
              label: 'Appearance',
              value: themeModeLabel,
              onTap: () {
                showCupertinoModalPopup<void>(
                  context: context,
                  builder: (ctx) => CupertinoActionSheet(
                    title: const Text('Appearance'),
                    actions: [
                      CupertinoActionSheetAction(
                        onPressed: () {
                          notifier.setSystemTheme();
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('System Default'),
                      ),
                      CupertinoActionSheetAction(
                        onPressed: () {
                          notifier.setDarkMode(false);
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('Light Mode'),
                      ),
                      CupertinoActionSheetAction(
                        onPressed: () {
                          notifier.setDarkMode(true);
                          Navigator.of(ctx).pop();
                        },
                        child: const Text('Dark Mode'),
                      ),
                    ],
                    cancelButton: CupertinoActionSheetAction(
                      isDefaultAction: true,
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s24),
        IosGroupedSection(
          header: 'INTERACTION',
          children: [
            _SwitchRow(
              label: 'Haptic Feedback',
              value: student.hapticsEnabled,
              accent: accent,
              onChanged: notifier.setHapticsEnabled,
            ),
            _SwitchRow(
              label: 'Textbooks Only by Default',
              value: student.textbooksOnly,
              accent: accent,
              onChanged: notifier.toggleTextbooksOnly,
            ),
          ],
        ),
      ],
    );
  }
}

/// 2. Billing & Plan Screen
class BillingScreen extends StatelessWidget {
  const BillingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);

    return _SettingsSubScaffold(
      title: 'Billing & Plan',
      children: [
        IosCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Free Plan', style: AppTypography.title2(context)),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                    child: Text(
                      'ACTIVE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                'Includes 25 daily AI questions, full textbook reader, and national past exams.',
                style: AppTypography.subhead(context),
              ),
              const SizedBox(height: AppSpacing.s16),
              SizedBox(
                width: double.infinity,
                child: IosPrimaryButton(
                  label: 'Upgrade to Aqoonle Plus',
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s24),
        const IosGroupedSection(
          header: 'PAYMENT METHODS',
          children: [
            _StaticInfoRow(
                label: 'EVC Plus / Zaad / Sahal', value: 'Coming soon'),
            _StaticInfoRow(label: 'Billing History', value: 'No invoices'),
          ],
        ),
      ],
    );
  }
}

/// 3. Usage & Limits Screen
class UsageLimitsScreen extends ConsumerWidget {
  const UsageLimitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final accent = AppColors.primary(context);
    final remaining =
        (student.dailyQueriesLimit - student.dailyQueriesUsed).clamp(0, 999);

    return _SettingsSubScaffold(
      title: 'Usage & Limits',
      children: [
        IosCard(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: student.usagePercent),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return Column(
                children: [
                  SizedBox(
                    width: 112,
                    height: 112,
                    child: CustomPaint(
                      painter: _UsageCirclePainter(
                        progress: value,
                        trackColor: AppColors.separator(context),
                        progressColor: accent,
                      ),
                      child: Center(
                        child: Text(
                          '${(value * 100).round()}%',
                          style: AppTypography.title1(context).copyWith(
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  Text(
                    '${student.dailyQueriesUsed} of ${student.dailyQueriesLimit} questions used today',
                    style: AppTypography.headline(context),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$remaining questions remaining · Resets daily at midnight',
                    style: AppTypography.footnote(context),
                    textAlign: TextAlign.center,
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.s24),
        const IosGroupedSection(
          header: 'QUOTA DETAILS',
          children: [
            _StaticInfoRow(label: 'Offline Textbooks', value: '3 downloaded'),
            _StaticInfoRow(label: 'Exam Practice', value: 'Unlimited'),
          ],
        ),
      ],
    );
  }
}

class _UsageCirclePainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  const _UsageCirclePainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 10) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _UsageCirclePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// 4. Notifications Screen
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);
    final accent = AppColors.primary(context);

    return _SettingsSubScaffold(
      title: 'Notifications',
      children: [
        IosGroupedSection(
          header: 'ALERTS',
          children: [
            _SwitchRow(
              label: 'Study Reminders',
              value: student.notificationsEnabled,
              accent: accent,
              onChanged: notifier.setNotificationsEnabled,
            ),
            const _StaticInfoRow(label: 'Exam Countdown', value: 'Enabled'),
            const _StaticInfoRow(
                label: 'New Curriculum Books', value: 'Enabled'),
          ],
        ),
      ],
    );
  }
}

/// 5. Security & Login (includes App Lock)
class SecurityScreen extends ConsumerWidget {
  const SecurityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);
    final accent = AppColors.primary(context);

    return _SettingsSubScaffold(
      title: 'Security & Login',
      children: [
        IosGroupedSection(
          header: 'SIGN-IN METHODS',
          children: [
            _StaticInfoRow(
              label: 'WhatsApp Verification',
              value: student.phone ?? '+252 61 •••••••',
            ),
            const _StaticInfoRow(label: 'Google Account', value: 'Not linked'),
          ],
        ),
        const SizedBox(height: AppSpacing.s24),
        IosGroupedSection(
          header: 'APP LOCK',
          children: [
            _SwitchRow(
              label: 'Require Passcode / Face ID',
              value: student.appLockEnabled,
              accent: accent,
              onChanged: notifier.setAppLockEnabled,
            ),
            const _StaticInfoRow(
                label: 'Active Sessions', value: 'This device'),
          ],
        ),
      ],
    );
  }
}

/// 6. Safety Screen
class SafetyScreen extends StatelessWidget {
  const SafetyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _SettingsSubScaffold(
      title: 'Safety',
      children: [
        IosGroupedSection(
          header: 'STUDY GUARDRAILS',
          children: [
            _StaticInfoRow(label: 'Curriculum Filtering', value: 'Strict'),
            _StaticInfoRow(label: 'Safe Study Mode', value: 'Always On'),
            _StaticInfoRow(label: 'Exam Integrity', value: 'Verified Only'),
          ],
        ),
      ],
    );
  }
}

/// 7. History & Data Screen (Improve App Toggle + Clear Chat History + Delete Account)
class HistoryDataScreen extends ConsumerWidget {
  const HistoryDataScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);
    final accent = AppColors.primary(context);

    return _SettingsSubScaffold(
      title: 'History & Data',
      children: [
        IosGroupedSection(
          header: 'DATA CONTROLS',
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: AppSpacing.s12,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Improve Aqoonle for everyone',
                          style: AppTypography.callout(context),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Allow anonymized study questions to improve answer quality.',
                          style: AppTypography.footnote(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  CupertinoSwitch(
                    value: student.improveModelData,
                    activeTrackColor: accent,
                    onChanged: (val) {
                      HapticFeedback.selectionClick();
                      notifier.setImproveModelData(val);
                    },
                  ),
                ],
              ),
            ),
            const _StaticInfoRow(label: 'Export Study Data', value: 'JSON'),
          ],
        ),
        const SizedBox(height: AppSpacing.s24),
        IosGroupedSection(
          header: 'DANGER ZONE',
          children: [
            _ActionRow(
              icon: CupertinoIcons.clear_thick_circled,
              label: 'Clear Chat History',
              color: AppColors.warning,
              onTap: () {
                showCupertinoDialog<void>(
                  context: context,
                  builder: (ctx) => CupertinoAlertDialog(
                    title: const Text('Clear Chat History?'),
                    content: const Text(
                      'All previous conversations in your sidebar will be permanently removed.',
                    ),
                    actions: [
                      CupertinoDialogAction(
                        child: const Text('Cancel'),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                      CupertinoDialogAction(
                        isDestructiveAction: true,
                        child: const Text('Clear All'),
                        onPressed: () {
                          notifier.clearAllThreads();
                          ChatApiService.instance.clearCache();
                          if (AuthApiService.isConfigured) {
                            ChatApiService.instance.clearAllThreads();
                          }
                          Navigator.of(ctx).pop();
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
            _ActionRow(
              icon: CupertinoIcons.trash,
              label: 'Delete Account',
              color: AppColors.destructive,
              onTap: () {
                showCupertinoDialog<void>(
                  context: context,
                  builder: (ctx) => CupertinoAlertDialog(
                    title: const Text('Delete Account?'),
                    content: const Text(
                      'Your profile, exam attempts, and chat history will be permanently deleted.',
                    ),
                    actions: [
                      CupertinoDialogAction(
                        child: const Text('Cancel'),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                      CupertinoDialogAction(
                        isDestructiveAction: true,
                        child: const Text('Delete Account'),
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          notifier.logout();
                          context.go(AppRoutes.login);
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// 8. Storage Screen
class StorageScreen extends ConsumerWidget {
  const StorageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final notifier = ref.read(studentProvider.notifier);

    return _SettingsSubScaffold(
      title: 'Storage',
      children: [
        IosGroupedSection(
          header: 'DEVICE STORAGE',
          children: [
            _StaticInfoRow(
              label: 'Offline Textbooks',
              value: '${student.cachedMb.toStringAsFixed(1)} MB',
            ),
            const _StaticInfoRow(label: 'Cached Past Exams', value: '4.2 MB'),
          ],
        ),
        const SizedBox(height: AppSpacing.s24),
        IosGroupedSection(
          children: [
            _ActionRow(
              icon: CupertinoIcons.trash,
              label: 'Clear App Cache',
              color: AppColors.destructive,
              onTap: () {
                HapticFeedback.lightImpact();
                notifier.clearAppCache();
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// 9. Help Center Screen (WhatsApp & Email Support)
class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _SettingsSubScaffold(
      title: 'Help Center',
      children: [
        IosGroupedSection(
          header: 'CONTACT SUPPORT',
          children: [
            _StaticInfoRow(
                label: 'WhatsApp Support', value: '+252 61 000 0000'),
            _StaticInfoRow(
                label: 'Email Support', value: 'support@aqoonle.com'),
            _StaticInfoRow(label: 'Response Time', value: 'Under 2 hours'),
          ],
        ),
      ],
    );
  }
}

/// 10. Report App Issue Screen
class ReportIssueScreen extends StatefulWidget {
  const ReportIssueScreen({super.key});

  @override
  State<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SettingsSubScaffold(
      title: 'Report App Issue',
      children: [
        IosCard(
          child: CupertinoTextField(
            controller: _controller,
            placeholder: 'Describe what happened...',
            maxLines: 5,
            minLines: 4,
            decoration: null,
            style: TextStyle(color: AppColors.label(context), fontSize: 16),
            placeholderStyle: TextStyle(
              color: AppColors.secondaryLabel(context),
              fontSize: 16,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        IosPrimaryButton(
          label: 'Send Report',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// 11. Legal & About Screens (Terms of Use, Privacy Policy, About Aqoonle)
class TermsOfUseScreen extends StatelessWidget {
  const TermsOfUseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SettingsSubScaffold(
      title: 'Terms of Use',
      children: [
        IosCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Aqoonle Terms of Use',
                  style: AppTypography.headline(context)),
              const SizedBox(height: AppSpacing.s8),
              Text(
                'Aqoonle provides curriculum-aligned textbook reading, national exam practice, and AI-assisted study explanations for Somali students. Content is intended strictly for educational study support.',
                style: AppTypography.body(context),
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                'Students must use the platform responsibly and verify examination answers against official ministry guidelines.',
                style: AppTypography.subhead(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SettingsSubScaffold(
      title: 'Privacy Policy',
      children: [
        IosCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Aqoonle Privacy Policy',
                  style: AppTypography.headline(context)),
              const SizedBox(height: AppSpacing.s8),
              Text(
                'We collect only the information required to personalize your curriculum, grade level, and study history. Your phone number or email is used solely for authentication.',
                style: AppTypography.body(context),
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                'You can clear your chat history or permanently delete your account at any time from Settings → History & Data.',
                style: AppTypography.subhead(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AboutAqoonleScreen extends StatelessWidget {
  const AboutAqoonleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);

    return _SettingsSubScaffold(
      title: 'About Aqoonle',
      children: [
        IosCard(
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: ShapeDecoration(
                  color: accent,
                  shape: AppSpacing.continuousShape(18),
                ),
                child: const Icon(
                  CupertinoIcons.book_fill,
                  color: CupertinoColors.white,
                  size: 32,
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
              Text('Aqoonle', style: AppTypography.title2(context)),
              const SizedBox(height: 4),
              Text(
                'Version 1.0.0',
                style: AppTypography.footnote(context),
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                'Built for Somali students across Somaliland and Somalia Federal curricula — combining official textbooks, national past exams, and curriculum-grounded AI tutoring.',
                style: AppTypography.subhead(context),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s24),
        const IosGroupedSection(
          header: 'APP INFO',
          children: [
            _StaticInfoRow(
                label: 'Support Email', value: 'support@aqoonle.com'),
            _StaticInfoRow(label: 'Build', value: '1.0.0 (MVP)'),
          ],
        ),
      ],
    );
  }
}

/// Top-right Animated Frosted Help Dropdown Menu (matching Chat Overflow Menu design).
Future<void> showHelpOverflowMenu(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close Help',
    barrierColor: CupertinoColors.black.withValues(alpha: 0.18),
    transitionDuration: const Duration(milliseconds: 230),
    pageBuilder: (dialogCtx, animation, _) {
      final isDark = AppColors.isDark(context);
      final topOffset = MediaQuery.of(context).padding.top + 60;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      void openPage(Widget page) {
        Navigator.of(dialogCtx).pop();
        Navigator.of(context).push(
          CupertinoPageRoute<void>(builder: (_) => page),
        );
      }

      return Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => Navigator.of(dialogCtx).pop(),
              behavior: HitTestBehavior.translucent,
            ),
          ),
          Positioned(
            top: topOffset,
            right: AppSpacing.s12,
            child: FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.86, end: 1.0).animate(curved),
                alignment: Alignment.topRight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                    child: Container(
                      width: 248,
                      decoration: BoxDecoration(
                        color: AppColors.glassFill(context),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.glassBorder(context),
                          width: 0.7,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: CupertinoColors.black.withValues(
                              alpha: isDark ? 0.48 : 0.14,
                            ),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: DefaultTextStyle(
                        style: AppTypography.body(context).copyWith(
                          decoration: TextDecoration.none,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _HelpMenuRow(
                              icon: CupertinoIcons.chat_bubble_2,
                              label: 'Help Center',
                              onTap: () => openPage(const HelpCenterScreen()),
                            ),
                            _HelpMenuRow(
                              icon: CupertinoIcons.exclamationmark_bubble,
                              label: 'Report App Issue',
                              onTap: () => openPage(const ReportIssueScreen()),
                            ),
                            Container(
                              height: 0.5,
                              color: AppColors.separator(context),
                            ),
                            _HelpMenuRow(
                              icon: CupertinoIcons.doc_plaintext,
                              label: 'Terms of Use',
                              onTap: () => openPage(const TermsOfUseScreen()),
                            ),
                            _HelpMenuRow(
                              icon: CupertinoIcons.lock_shield,
                              label: 'Privacy Policy',
                              onTap: () =>
                                  openPage(const PrivacyPolicyScreen()),
                            ),
                            _HelpMenuRow(
                              icon: CupertinoIcons.info_circle,
                              label: 'About Aqoonle',
                              onTap: () => openPage(const AboutAqoonleScreen()),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _HelpMenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HelpMenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: 12,
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: AppColors.label(context)),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppColors.label(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _ChoiceRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: 13,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.callout(context),
              ),
            ),
            if (value.isNotEmpty) ...[
              const SizedBox(width: AppSpacing.s8),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.footnote(context),
              ),
            ],
            const SizedBox(width: AppSpacing.s4),
            Icon(
              CupertinoIcons.chevron_forward,
              size: 14,
              color: AppColors.secondaryLabel(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final Color accent;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    required this.label,
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: 10,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.callout(context),
            ),
          ),
          CupertinoSwitch(
            value: value,
            activeTrackColor: accent,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              onChanged(v);
            },
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: 13,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StaticInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _StaticInfoRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: 14,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.callout(context),
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: AppTypography.footnote(context),
          ),
        ],
      ),
    );
  }
}
