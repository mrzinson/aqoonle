import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/storage/session_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../billing/domain/billing_models.dart';
import '../../../billing/presentation/billing_provider.dart';

/// Displays an iOS-style animated frosted overflow menu anchored at the top-right.
Future<void> showChatOverflowMenu({
  required BuildContext context,
  required VoidCallback onOpenFilters,
  required VoidCallback onClearChat,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Xir liiska',
    barrierColor: CupertinoColors.black.withValues(alpha: 0.18),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return _ChatOverflowOverlay(
        animation: animation,
        onOpenFilters: onOpenFilters,
        onClearChat: onClearChat,
      );
    },
  );
}

class _ChatOverflowOverlay extends ConsumerWidget {
  final Animation<double> animation;
  final VoidCallback onOpenFilters;
  final VoidCallback onClearChat;

  const _ChatOverflowOverlay({
    required this.animation,
    required this.onOpenFilters,
    required this.onClearChat,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final student = ref.watch(studentProvider);
    final billing = ref.watch(billingProvider);
    final notifier = ref.read(studentProvider.notifier);
    final strings = AppStrings(student.language);
    final isDark = AppColors.isDark(context);
    final topOffset = MediaQuery.of(context).padding.top + 60;

    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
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
                    width: 268,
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
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Live Billing & Usage Card (taps -> Billing & Plan)
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.s12),
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                Navigator.of(context).pop();
                                context.push(AppRoutes.billing);
                              },
                              child: _UsageMeterBox(
                                billing: billing,
                                strings: strings,
                              ),
                            ),
                          ),
                          Container(
                              height: 0.5, color: AppColors.separator(context)),

                          // 2. Dark / Light Mode Toggle Row
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s16,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isDark
                                      ? CupertinoIcons.moon_stars_fill
                                      : CupertinoIcons.sun_max_fill,
                                  size: 19,
                                  color: AppColors.primary(context),
                                ),
                                const SizedBox(width: AppSpacing.s12),
                                Expanded(
                                  child: Text(
                                    isDark
                                        ? strings.darkMode
                                        : strings.lightMode,
                                    style:
                                        AppTypography.callout(context).copyWith(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                CupertinoSwitch(
                                  value: isDark,
                                  activeTrackColor: AppColors.primary(context),
                                  onChanged: (val) {
                                    HapticFeedback.selectionClick();
                                    notifier.setDarkMode(val);
                                  },
                                ),
                              ],
                            ),
                          ),
                          Container(
                              height: 0.5, color: AppColors.separator(context)),

                          // 2b. Language Switcher Row (EN <-> SO)
                          _OverflowMenuItem(
                            icon: CupertinoIcons.globe,
                            label:
                                '${strings.appLanguage}: ${student.language == 'so' ? 'Somali' : 'English'}',
                            onTap: () {
                              notifier.setLanguage(
                                student.language == 'so' ? 'en' : 'so',
                              );
                            },
                          ),
                          Container(
                              height: 0.5, color: AppColors.separator(context)),

                          // 3. Menu Actions
                          _OverflowMenuItem(
                            icon: CupertinoIcons.slider_horizontal_3,
                            label: strings.aiPreferences,
                            onTap: () {
                              Navigator.of(context).pop();
                              onOpenFilters();
                            },
                          ),
                          _OverflowMenuItem(
                            icon: CupertinoIcons.calendar_today,
                            label: 'Study Coach',
                            onTap: () {
                              Navigator.of(context).pop();
                              context.push(AppRoutes.studyCoach);
                            },
                          ),
                          _OverflowMenuItem(
                            icon: CupertinoIcons.book,
                            label: strings.library,
                            onTap: () {
                              Navigator.of(context).pop();
                              context.push(AppRoutes.library);
                            },
                          ),
                          _OverflowMenuItem(
                            icon: CupertinoIcons.doc_text,
                            label: strings.exams,
                            onTap: () {
                              Navigator.of(context).pop();
                              context.push(AppRoutes.exams);
                            },
                          ),
                          _OverflowMenuItem(
                            icon: CupertinoIcons.settings,
                            label: strings.settings,
                            onTap: () {
                              Navigator.of(context).pop();
                              context.push(AppRoutes.settings);
                            },
                          ),
                          Container(
                              height: 0.5, color: AppColors.separator(context)),
                          _OverflowMenuItem(
                            icon: CupertinoIcons.trash,
                            label: strings.clearChat,
                            isDestructive: true,
                            onTap: () {
                              Navigator.of(context).pop();
                              onClearChat();
                            },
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
  }
}

class _UsageMeterBox extends StatelessWidget {
  final BillingStatusModel billing;
  final AppStrings strings;

  const _UsageMeterBox({
    required this.billing,
    required this.strings,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    final isDark = AppColors.isDark(context);
    final isFree = billing.plan == 'free_trial';
    final percent = (billing.remainingPercent / 100.0).clamp(0.0, 1.0);
    final trialLeft =
        (billing.trialDailyLimit - billing.trialMessagesUsedToday).clamp(0, 99);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(
        color: isDark
            ? const Color(0xFF141418)
            : AppColors.cardBackground(context).withValues(alpha: 0.9),
        shape: AppSpacing.continuousShape(
          AppSpacing.radiusCard,
          side: BorderSide(
            color: accent.withValues(alpha: isDark ? 0.25 : 0.16),
            width: 0.8,
          ),
        ),
        shadows: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.10 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: percent),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, animatedValue, _) {
          final pctText = '${(animatedValue * 100).round()}%';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: CustomPaint(
                      painter: _RingPainter(
                        progress: animatedValue.clamp(0.0, 1.0),
                        trackColor: AppColors.separator(context),
                        progressColor: accent,
                      ),
                      child: Center(
                        child: Text(
                          pctText,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${billing.planName} Plan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.label(context),
                                ),
                              ),
                            ),
                            Icon(
                              CupertinoIcons.chevron_forward,
                              size: 13,
                              color: AppColors.tertiaryLabel(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isFree
                              ? '${billing.trialMessagesUsedToday} / ${billing.trialDailyLimit} ${strings.questionsToday}'
                              : '\$${billing.planPriceUsd.toStringAsFixed(2)} · ${billing.remainingPercent}% haray',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.secondaryLabel(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                child: Container(
                  height: 6,
                  width: double.infinity,
                  color: AppColors.separator(context),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: animatedValue.clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.45),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      isFree
                          ? '$trialLeft haray maanta'
                          : billing.isExpired
                              ? 'Dhacay'
                              : '${billing.daysLeft} maalmood haray',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.tertiaryLabel(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Text(
                    isFree ? 'Upgrade →' : 'Manage →',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  const _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 4) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.progressColor != progressColor;
}

class _OverflowMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const _OverflowMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        isDestructive ? AppColors.destructive : AppColors.label(context);

    return CupertinoButton(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: 11,
      ),
      minimumSize: const Size(double.infinity, 42),
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Row(
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
