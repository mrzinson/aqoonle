import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';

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
            CupertinoButton(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: AppSpacing.s12,
              ),
              onPressed: () {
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
                          Navigator.of(ctx).pop();
                        },
                      ),
                    ],
                  ),
                );
              },
              child: const Row(
                children: [
                  Icon(CupertinoIcons.clear_thick_circled,
                      size: 20, color: AppColors.warning),
                  SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Text(
                      'Clear Chat History',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppColors.warning,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: AppSpacing.s12,
              ),
              onPressed: () {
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
              child: const Row(
                children: [
                  Icon(CupertinoIcons.trash,
                      size: 20, color: AppColors.destructive),
                  SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Text(
                      'Delete Account',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppColors.destructive,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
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
            CupertinoButton(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: AppSpacing.s12,
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                notifier.clearAppCache();
              },
              child: const Center(
                child: Text(
                  'Clear App Cache',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppColors.destructive,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 9. Help Modal Sheet (Help Center with WhatsApp & Email, Report Issue, Terms, Privacy)
Future<void> showHelpSheet(BuildContext context) {
  return showCupertinoModalPopup<void>(
    context: context,
    builder: (ctx) => const _HelpSheet(),
  );
}

class _HelpSheet extends StatelessWidget {
  const _HelpSheet();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusSheet)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: const EdgeInsets.only(
            top: AppSpacing.s12,
            bottom: AppSpacing.s24,
          ),
          decoration: BoxDecoration(
            color: AppColors.background(context).withValues(alpha: 0.95),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppSpacing.radiusSheet),
            ),
            border: Border(
              top:
                  BorderSide(color: AppColors.glassBorder(context), width: 0.6),
            ),
          ),
          child: SafeArea(
            top: false,
            child: DefaultTextStyle(
              style: AppTypography.body(context).copyWith(
                decoration: TextDecoration.none,
              ),
              child: Padding(
                padding: AppSpacing.screenPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 5,
                        decoration: BoxDecoration(
                          color: AppColors.separator(context),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    Row(
                      children: [
                        Expanded(
                          child: Text('Help & Support',
                              style: AppTypography.title2(context)),
                        ),
                        IosGlassCircleButton(
                          icon: CupertinoIcons.xmark,
                          size: 36,
                          semanticLabel: 'Close',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    IosGroupedSection(
                      header: 'HELP CENTER',
                      children: [
                        _ChoiceRow(
                          label: 'WhatsApp Support',
                          value: 'Chat with us',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        _ChoiceRow(
                          label: 'Email Support',
                          value: 'support@aqoonle.com',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    IosGroupedSection(
                      header: 'LEGAL & FEEDBACK',
                      children: [
                        _ChoiceRow(
                          label: 'Report App Issue',
                          value: '',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        _ChoiceRow(
                          label: 'Terms of Use',
                          value: '',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        _ChoiceRow(
                          label: 'Privacy Policy',
                          value: '',
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const _StaticInfoRow(
                          label: 'App Version',
                          value: '1.0.0',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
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
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s12,
      ),
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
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
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.footnote(context),
              ),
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
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: AppTypography.footnote(context),
            ),
          ),
        ],
      ),
    );
  }
}
