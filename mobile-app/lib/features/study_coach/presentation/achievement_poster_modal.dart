import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/aqoonle_logo.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../data/study_coach_provider.dart';

Future<void> showAchievementPosterModal(
  BuildContext context, {
  required String studentName,
  required String planTitle,
  required int rangeDays,
  required StudyDashboardStats stats,
}) async {
  await showCupertinoModalPopup<void>(
    context: context,
    builder: (ctx) => _AchievementPosterSheet(
      studentName: studentName,
      planTitle: planTitle,
      rangeDays: rangeDays,
      stats: stats,
    ),
  );
}

class _AchievementPosterSheet extends StatelessWidget {
  final String studentName;
  final String planTitle;
  final int rangeDays;
  final StudyDashboardStats stats;

  const _AchievementPosterSheet({
    required this.studentName,
    required this.planTitle,
    required this.rangeDays,
    required this.stats,
  });

  String get _badge {
    if (stats.readinessPercent >= 85) return 'A+';
    if (stats.readinessPercent >= 75) return 'A';
    if (stats.readinessPercent >= 60) return 'B';
    return 'RISING';
  }

  Future<void> _copySummary(BuildContext context) async {
    final text = StringBuffer()
      ..writeln('🏆 AQOONLE ACHIEVEMENT POSTER')
      ..writeln('Ardayga: $studentName')
      ..writeln('Qorshaha: $planTitle ($rangeDays maalmood)')
      ..writeln('• Readiness: ${stats.readinessPercent}% ($_badge)')
      ..writeln('• On-Time Rate: ${stats.onTimePercent}%')
      ..writeln('• Study Time: ${stats.totalMinutes} min')
      ..writeln('• Streak: ${stats.streakDays} maalmood')
      ..writeln('Baro faham, ha baran xafid. — Aqoonle');
    await Clipboard.setData(ClipboardData(text: text.toString()));
    HapticFeedback.mediumImpact();
    if (!context.mounted) return;
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('La Koobiyeyey!'),
        content: const Text(
          'Screenshot ka qaad poster-kan ama qoraalka koobiyaysan ku share garee WhatsApp Status, waalidka, ama macallinka!',
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.background(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color:
                      AppColors.tertiaryLabel(context).withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              // High-contrast editorial poster card wrapped in RepaintBoundary
              RepaintBoundary(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF0E0E12), Color(0xFF1E1310)],
                    ),
                    border: Border.all(
                      color: const Color(0xFFFF7A45).withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const AqoonleLogo(size: 38, radius: 11),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'AQOONLE',
                                  style: TextStyle(
                                    color: CupertinoColors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.8,
                                  ),
                                ),
                                Text(
                                  'ACHIEVEMENT REPORT',
                                  style: TextStyle(
                                    color: Color(0xFFFF8E61),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF7A45)
                                  .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(0xFFFF7A45),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              _badge,
                              style: const TextStyle(
                                color: Color(0xFFFF9F78),
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        studentName.isEmpty ? 'Aqoonle Student' : studentName,
                        style: const TextStyle(
                          color: CupertinoColors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$planTitle · $rangeDays maalmood',
                        style: TextStyle(
                          color: CupertinoColors.white.withValues(alpha: 0.72),
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: _posterStat(
                              '${stats.readinessPercent}%',
                              'Readiness',
                              highlight: true,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _posterStat(
                              '${stats.onTimePercent}%',
                              'On-Time',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _posterStat(
                              '${stats.totalMinutes}m',
                              'Study Time',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _posterStat(
                              '${stats.streakDays}d',
                              'Streak',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Container(
                        height: 0.7,
                        color: CupertinoColors.white.withValues(alpha: 0.14),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '“Baro faham, ha baran xafid.”',
                            style: TextStyle(
                              color:
                                  CupertinoColors.white.withValues(alpha: 0.78),
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          Text(
                            'aqoonle',
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              IosPrimaryButton(
                label: 'Copy & Share (WhatsApp / Status)',
                onPressed: () => _copySummary(context),
              ),
              const SizedBox(height: 6),
              CupertinoButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Close',
                  style: TextStyle(color: AppColors.secondaryLabel(context)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _posterStat(String value, String label, {bool highlight = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      decoration: BoxDecoration(
        color: highlight
            ? const Color(0xFFFF7A45).withValues(alpha: 0.16)
            : CupertinoColors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlight
              ? const Color(0xFFFF7A45).withValues(alpha: 0.45)
              : CupertinoColors.white.withValues(alpha: 0.10),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color:
                  highlight ? const Color(0xFFFF9669) : CupertinoColors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: CupertinoColors.white.withValues(alpha: 0.65),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
