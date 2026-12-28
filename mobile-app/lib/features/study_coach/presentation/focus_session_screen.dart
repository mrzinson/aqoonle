import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../data/study_coach_provider.dart';

class FocusSessionScreen extends ConsumerStatefulWidget {
  final StudyPlanItemModel item;
  final String? planId;

  const FocusSessionScreen({
    super.key,
    required this.item,
    this.planId,
  });

  @override
  ConsumerState<FocusSessionScreen> createState() => _FocusSessionScreenState();
}

class _FocusSessionScreenState extends ConsumerState<FocusSessionScreen> {
  Timer? _timer;
  int _elapsedSeconds = 0;
  bool _running = true;

  @override
  void initState() {
    super.initState();
    _startTicker();
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_running || !mounted) return;
      setState(() => _elapsedSeconds++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatClock(int totalSec) {
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _finishSession() async {
    _timer?.cancel();
    HapticFeedback.mediumImpact();

    int selectedScore = 80;
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => CupertinoAlertDialog(
          title: const Text('Mastery Check'),
          content: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(
              children: [
                Text(
                  'Intee baad ka fahantay casharka ${widget.item.subject}?',
                  style: const TextStyle(fontSize: 13.5),
                ),
                const SizedBox(height: 12),
                CupertinoSlidingSegmentedControl<int>(
                  groupValue: selectedScore,
                  children: const {
                    45: Text('45%'),
                    70: Text('70%'),
                    90: Text('90%'),
                  },
                  onValueChanged: (v) {
                    if (v != null) setDialogState(() => selectedScore = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Sii wad'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Kaydi'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) {
      _startTicker();
      return;
    }

    final log = await ref.read(studyCoachProvider.notifier).logSession(
          planId: widget.planId,
          itemId: widget.item.id,
          subject: widget.item.subject,
          scheduledMinutes: widget.item.durationMinutes,
          actualSeconds: _elapsedSeconds,
          quizScore: selectedScore,
        );

    if (!mounted) return;
    final statusLabel = log.attendanceStatus == 'on_time'
        ? 'On Time ✅'
        : log.attendanceStatus == 'early_exit'
            ? 'Early Exit (ka yar 80%)'
            : log.attendanceStatus;
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title:
            Text(log.mastered ? 'Hambalyo! 🎉' : 'Si fiican baad u dadaashay'),
        content: Text(
          'Xaaladda: $statusLabel\nDhibcaha: $selectedScore%\nDashboard-kaaga waa la cusboonaysiiyay.',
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
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    final totalTarget = widget.item.durationMinutes * 60;
    final remaining = (totalTarget - _elapsedSeconds).clamp(0, totalTarget);
    final progress = totalTarget == 0
        ? 0.0
        : (_elapsedSeconds / totalTarget).clamp(0.0, 1.0);

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.item.subject),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _finishSession,
          child: const Text('Finish'),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s20),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 210,
                height: 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.cardBackground(context),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.35),
                    width: 6,
                  ),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatClock(remaining),
                      style: TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: AppColors.label(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(progress * 100).round()}% done',
                      style: AppTypography.footnote(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                widget.item.topic ?? 'Focused Textbook Study',
                style: AppTypography.title2(context),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Fur buuggaaga ama AI Exam si aad casharkan u fahamto.',
                style: AppTypography.subhead(context),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: IosCard(
                      onTap: () => context.push(AppRoutes.library),
                      child: Column(
                        children: [
                          Icon(CupertinoIcons.book_fill, color: accent),
                          const SizedBox(height: 6),
                          Text('Open Books',
                              style: AppTypography.footnote(context)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: IosCard(
                      onTap: () => context.push(AppRoutes.aiExam),
                      child: Column(
                        children: [
                          Icon(CupertinoIcons.doc_checkmark_fill,
                              color: accent),
                          const SizedBox(height: 6),
                          Text('Micro-Quiz',
                              style: AppTypography.footnote(context)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: CupertinoButton(
                      color: AppColors.cardBackground(context),
                      borderRadius: BorderRadius.circular(14),
                      onPressed: () => setState(() => _running = !_running),
                      child: Text(
                        _running ? 'Pause' : 'Resume',
                        style: TextStyle(
                          color: AppColors.label(context),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: IosPrimaryButton(
                      label: 'Dhammee',
                      onPressed: _finishSession,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
