import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../domain/ai_exam_models.dart';

class AiExamResultScreen extends StatelessWidget {
  final AiExamResult result;

  const AiExamResultScreen({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.primary(context);
    final wrongItems = result.items.where((i) => !i.isCorrect).toList();
    final passed = result.percent >= 60;

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.s16,
              MediaQuery.of(context).padding.top + 76,
              AppSpacing.s16,
              AppSpacing.s40,
            ),
            children: [
              // 1. School-style Report Card
              IosCard(
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusPill),
                          ),
                          child: Text(
                            result.sourceMode == 'textbook'
                                ? 'MANHAJKA (BOOK)'
                                : 'AQOONLE AI EXAM',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: (passed
                                    ? AppColors.success
                                    : AppColors.destructive)
                                .withValues(alpha: 0.16),
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusPill),
                          ),
                          child: Text(
                            'Grade ${result.letterGrade}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: passed
                                  ? AppColors.success
                                  : AppColors.destructive,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: result.percent / 100.0),
                      duration: const Duration(milliseconds: 750),
                      curve: Curves.easeOutCubic,
                      builder: (_, value, __) => SizedBox(
                        width: 120,
                        height: 120,
                        child: CustomPaint(
                          painter: _ScoreRingPainter(
                            progress: value.clamp(0.0, 1.0),
                            trackColor: AppColors.separator(context),
                            progressColor: passed ? AppColors.success : accent,
                          ),
                          child: Center(
                            child: Text(
                              '${(value * 100).round()}%',
                              style: AppTypography.title1(context).copyWith(
                                color: passed ? AppColors.success : accent,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    Text(
                      '${result.score.toStringAsFixed(result.score == result.score.roundToDouble() ? 0 : 1)} / ${result.maxScore.round()} Dhibcood',
                      style: AppTypography.title2(context),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      result.remark,
                      style: AppTypography.subhead(context),
                      textAlign: TextAlign.center,
                    ),
                    if (wrongItems.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.s16),
                      SizedBox(
                        width: double.infinity,
                        child: CupertinoButton(
                          color: AppColors.success,
                          borderRadius: BorderRadius.circular(14),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          onPressed: () {
                            HapticFeedback.mediumImpact();
                            Navigator.of(context).push(
                              CupertinoPageRoute<void>(
                                builder: (_) => _GreenPenReviewScreen(
                                  subject: result.subject,
                                  wrongItems: wrongItems,
                                ),
                              ),
                            );
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                CupertinoIcons.pencil_outline,
                                size: 18,
                                color: CupertinoColors.white,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Ka Shaqee Kuwii Aad Khaladday (${wrongItems.length})',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: CupertinoColors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s20),

              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.s8),
                child: Text(
                  'DIB-U-EEGISTA SU’AALAHA',
                  style: AppTypography.caption(context),
                ),
              ),

              for (final item in result.items) ...[
                _ReviewQuestionCard(item: item),
                const SizedBox(height: AppSpacing.s12),
              ],

              const SizedBox(height: AppSpacing.s8),
              SizedBox(
                width: double.infinity,
                child: IosPrimaryButton(
                  label: 'Ku Noqo Sameeyaha Imtixaanka',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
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
              title: result.subject,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewQuestionCard extends StatelessWidget {
  final AiExamGradedItem item;

  const _ReviewQuestionCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final statusColor =
        item.isCorrect ? AppColors.success : AppColors.destructive;

    return IosCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                item.isCorrect
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.xmark_circle_fill,
                size: 18,
                color: statusColor,
              ),
              const SizedBox(width: 8),
              Text(
                'Su’aasha ${item.number}',
                style: AppTypography.headline(context).copyWith(
                  color: statusColor,
                ),
              ),
              const Spacer(),
              Text(
                '${item.score.toStringAsFixed(item.score == item.score.roundToDouble() ? 0 : 1)} / 1',
                style: AppTypography.caption(context).copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(item.question, style: AppTypography.body(context)),
          const SizedBox(height: AppSpacing.s12),
          Text(
            'Jawaabtaada: ${item.studentAnswer.isEmpty ? "Lama qorin" : item.studentAnswer}',
            style: AppTypography.subhead(context).copyWith(
              color: statusColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (!item.isCorrect) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.45),
                  width: 0.7,
                ),
              ),
              child: Text(
                'Qalin Cagaar ah: ${item.greenPenCorrection}',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                  color: AppColors.success,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Focused Green-Pen practice screen for ONLY the questions the student missed.
class _GreenPenReviewScreen extends StatefulWidget {
  final String subject;
  final List<AiExamGradedItem> wrongItems;

  const _GreenPenReviewScreen({
    required this.subject,
    required this.wrongItems,
  });

  @override
  State<_GreenPenReviewScreen> createState() => _GreenPenReviewScreenState();
}

class _GreenPenReviewScreenState extends State<_GreenPenReviewScreen> {
  int _index = 0;
  final Map<int, bool> _revealed = {};
  final TextEditingController _practiceCtrl = TextEditingController();

  @override
  void dispose() {
    _practiceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.wrongItems[_index];
    final isRevealed = _revealed[_index] ?? false;

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      child: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.s16,
              MediaQuery.of(context).padding.top + 76,
              AppSpacing.s16,
              AppSpacing.s40,
            ),
            children: [
              Row(
                children: [
                  Text(
                    'Qalin Cagaar ah · ${_index + 1} / ${widget.wrongItems.length}',
                    style: AppTypography.caption(context).copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Su’aasha ${item.number}',
                      style: AppTypography.caption(context),
                    ),
                    const SizedBox(height: 6),
                    Text(item.question, style: AppTypography.title2(context)),
                    const SizedBox(height: AppSpacing.s12),
                    Text(
                      'Khaladkaagii hore: ${item.studentAnswer.isEmpty ? "Lama qorin" : item.studentAnswer}',
                      style: AppTypography.subhead(context).copyWith(
                        color: AppColors.destructive,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    CupertinoTextField(
                      controller: _practiceCtrl,
                      minLines: 2,
                      maxLines: 4,
                      placeholder: 'Halkan mar kale ku tijaabi jawaabtaada...',
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.separator(context),
                          width: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    SizedBox(
                      width: double.infinity,
                      child: CupertinoButton(
                        color: AppColors.success,
                        borderRadius: BorderRadius.circular(12),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() => _revealed[_index] = true);
                        },
                        child: Text(
                          isRevealed
                              ? 'Saxitaanka Qalinka Cagaaran ✓'
                              : 'Eeg Saxitaanka Qalinka Cagaaran',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: CupertinoColors.white,
                          ),
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: isRevealed
                          ? Container(
                              width: double.infinity,
                              margin:
                                  const EdgeInsets.only(top: AppSpacing.s16),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.success.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.success,
                                  width: 1.0,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(
                                        CupertinoIcons.pencil_circle_fill,
                                        size: 18,
                                        color: AppColors.success,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Saxitaanka Macallinka (Qalin Cagaar)',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Jawaabta Saxda ah: ${item.correctAnswer}',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.success,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    item.greenPenCorrection,
                                    style:
                                        AppTypography.subhead(context).copyWith(
                                      color: AppColors.label(context),
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s20),
              Row(
                children: [
                  if (_index > 0)
                    Expanded(
                      child: CupertinoButton(
                        color: AppColors.cardBackground(context),
                        borderRadius: BorderRadius.circular(14),
                        onPressed: () {
                          _practiceCtrl.clear();
                          setState(() => _index -= 1);
                        },
                        child: Text(
                          'Hore',
                          style: TextStyle(color: AppColors.label(context)),
                        ),
                      ),
                    ),
                  if (_index > 0) const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: IosPrimaryButton(
                      label: _index < widget.wrongItems.length - 1
                          ? 'Su’aasha Xigta'
                          : 'Dhammaystir ✓',
                      onPressed: () {
                        if (_index < widget.wrongItems.length - 1) {
                          _practiceCtrl.clear();
                          setState(() => _index += 1);
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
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
              title: '${widget.subject} · Qalin Cagaar',
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  const _ScoreRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 8;
    const stroke = 9.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -1.570796,
      6.283185 * progress,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.progressColor != progressColor;
}
