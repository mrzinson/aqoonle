import 'package:flutter/cupertino.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/aqoonle_logo.dart';
import '../../domain/billing_models.dart';

/// Animated Mastercard-inspired plan card displaying remaining balance ($ + %)
/// and expiry without exposing internal margin/token math.
class MastercardPlanCard extends StatelessWidget {
  final BillingStatusModel status;
  final String studentName;

  const MastercardPlanCard({
    super.key,
    required this.status,
    required this.studentName,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    final isPro = status.plan == 'pro';
    final isPlus = status.plan == 'plus';
    final isFree = status.plan == 'free_trial';

    final List<Color> gradientColors = isPro
        ? [
            const Color(0xFF1A1412),
            const Color(0xFF332018),
            const Color(0xFF1E1918)
          ]
        : isPlus
            ? [
                const Color(0xFF17181E),
                const Color(0xFF26232B),
                const Color(0xFF18191F)
              ]
            : [
                const Color(0xFF1D1E22),
                const Color(0xFF2A2B30),
                const Color(0xFF191A1E)
              ];

    final ratio = (status.remainingPercent / 100.0).clamp(0.0, 1.0);
    final trialLeft =
        (status.trialDailyLimit - status.trialMessagesUsedToday).clamp(0, 999);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isPro
              ? accent.withValues(alpha: 0.45)
              : CupertinoColors.white.withValues(alpha: 0.14),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: CupertinoColors.black.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: AQOONLE logo + Plan badge + Mastercard circles
          Row(
            children: [
              const AqoonleLogo(size: 28, radius: 8, forceDark: true),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.50),
                    width: 0.6,
                  ),
                ),
                child: Text(
                  status.planName.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (!isFree && status.isExpired)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.destructive.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: const Text(
                    'EXPIRED',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.destructive,
                    ),
                  ),
                ),
              const Spacer(),
              // Mastercard overlapping dual circles
              SizedBox(
                width: 44,
                height: 26,
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              const Color(0xFFEB001B).withValues(alpha: 0.88),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              const Color(0xFFF79E1B).withValues(alpha: 0.88),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.s20),

          // Main balance ($ + %)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isFree ? 'FREE TRIAL TODAY' : 'QORSHAHAAGA FIRFIRCOON',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.9,
                        color: CupertinoColors.white.withValues(alpha: 0.55),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isFree
                          ? '$trialLeft / ${status.trialDailyLimit} fariin'
                          : '\$${status.planPriceUsd.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        color: CupertinoColors.white,
                      ),
                    ),
                  ],
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: status.remainingPercent.toDouble()),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (_, val, __) => Text(
                  '${val.round()}%',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: status.remainingPercent <= 15
                        ? AppColors.warning
                        : accent,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.s12),

          // Animated progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            child: Container(
              height: 7,
              width: double.infinity,
              color: CupertinoColors.white.withValues(alpha: 0.12),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: ratio),
                duration: const Duration(milliseconds: 650),
                curve: Curves.easeOutCubic,
                builder: (_, val, __) => FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: val,
                  child: Container(
                    decoration: BoxDecoration(
                      color: status.remainingPercent <= 15
                          ? AppColors.warning
                          : accent,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.s16),

          // Footer row: cardholder + expiry
          Row(
            children: [
              Expanded(
                child: Text(
                  studentName.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.0,
                    color: CupertinoColors.white.withValues(alpha: 0.78),
                  ),
                ),
              ),
              Text(
                isFree
                    ? 'Text Only · Daily Reset'
                    : status.isExpired
                        ? 'Waqtigii wuu dhacay'
                        : '${status.daysLeft} maalmood haray',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: CupertinoColors.white.withValues(alpha: 0.68),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
