import 'package:flutter/cupertino.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/aqoonle_logo.dart';
import '../../domain/billing_models.dart';

/// Animated subscription pass card displaying remaining balance ($ + %),
/// expiry, and the active mobile-money provider badge (Zaad, eDahab, EVC Plus).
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
    final provider = status.resolvedProvider;

    final List<Color> gradientColors = provider == 'zaad'
        ? [
            const Color(0xFF101926),
            const Color(0xFF1B2B40),
            const Color(0xFF121822),
          ]
        : provider == 'edahab'
            ? [
                const Color(0xFF121F18),
                const Color(0xFF1C3024),
                const Color(0xFF141B17),
              ]
            : provider == 'evc_plus'
                ? [
                    const Color(0xFF111D22),
                    const Color(0xFF182E35),
                    const Color(0xFF13191D),
                  ]
                : isPro
                    ? [
                        const Color(0xFF1A1412),
                        const Color(0xFF332018),
                        const Color(0xFF1E1918),
                      ]
                    : isPlus
                        ? [
                            const Color(0xFF17181E),
                            const Color(0xFF26232B),
                            const Color(0xFF18191F),
                          ]
                        : [
                            const Color(0xFF1D1E22),
                            const Color(0xFF2A2B30),
                            const Color(0xFF191A1E),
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
              // Dynamic mobile-money provider badge (Zaad / eDahab / EVC Plus)
              _ActiveProviderPassBadge(provider: provider, isFree: isFree),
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

class _ActiveProviderPassBadge extends StatelessWidget {
  final String? provider;
  final bool isFree;

  const _ActiveProviderPassBadge({
    required this.provider,
    required this.isFree,
  });

  @override
  Widget build(BuildContext context) {
    final String? assetPath = switch (provider) {
      'zaad' => 'assets/images/logo_zaad.png',
      'edahab' => 'assets/images/logo_edahab.png',
      'evc_plus' => 'assets/images/logo_evc_plus.png',
      _ => null,
    };

    if (assetPath != null) {
      return Container(
        height: 30,
        width: 64,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: CupertinoColors.white,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          border: Border.all(
            color: CupertinoColors.white.withValues(alpha: 0.4),
            width: 0.6,
          ),
        ),
        child: Image.asset(assetPath, fit: BoxFit.contain),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: CupertinoColors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(
          color: CupertinoColors.white.withValues(alpha: 0.18),
          width: 0.6,
        ),
      ),
      child: Text(
        isFree ? 'TRIAL PASS' : 'AQOONLE',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: CupertinoColors.white.withValues(alpha: 0.82),
        ),
      ),
    );
  }
}
