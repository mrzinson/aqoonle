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
import '../../../../shared/widgets/aqoonle_logo.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_glass_pill.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../../billing/presentation/billing_provider.dart';
import '../data/ai_exam_api_service.dart';
import '../domain/ai_exam_models.dart';
import 'ai_exam_session_screen.dart';

class AiExamSetupScreen extends ConsumerStatefulWidget {
  const AiExamSetupScreen({super.key});

  @override
  ConsumerState<AiExamSetupScreen> createState() => _AiExamSetupScreenState();
}

class _AiExamSetupScreenState extends ConsumerState<AiExamSetupScreen> {
  static const _subjects = [
    'Biology',
    'Chemistry',
    'Physics',
    'Mathematics',
    'English',
    'Somali',
    'Islamic',
    'History',
    'Geography',
  ];

  String _subject = 'Biology';
  final TextEditingController _topicCtrl = TextEditingController();
  String _difficulty = 'medium';
  String _format = 'mixed';
  int _count = 10;
  int _minutes = 10;
  bool _generating = false;
  List<AiExamHistoryItem> _history = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(billingProvider.notifier).refresh();
      final list = await AiExamApiService.instance.fetchHistory();
      if (mounted) setState(() => _history = list);
    });
  }

  @override
  void dispose() {
    _topicCtrl.dispose();
    super.dispose();
  }

  void _showUpgradeDialog(String message) {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Qorshe Cusboonaysii'),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            child: const Text('Hadhow'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Dooro Qorshe'),
            onPressed: () {
              Navigator.of(ctx).pop();
              context.push(AppRoutes.billing);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _startExam() async {
    final billing = ref.read(billingProvider);
    if (billing.plan == 'free_trial') {
      _showUpgradeDialog(
        'AI Exam Generator ma furna Free Trial-ka. Ku bilow Starter (\$0.50) si aad 1 imtixaan u hesho, ama Plus (\$2) / Pro (\$5)!',
      );
      return;
    }

    setState(() => _generating = true);
    final student = ref.read(studentProvider);
    try {
      final session = await AiExamApiService.instance.generateExam(
        subject: _subject,
        topic: _topicCtrl.text,
        difficulty: _difficulty,
        questionFormat: _format,
        questionCount: _count,
        durationMinutes: _minutes,
        language: student.language,
      );
      ref.read(billingProvider.notifier).refresh();
      if (!mounted) return;
      setState(() => _generating = false);
      await Navigator.of(context).push(
        CupertinoPageRoute<void>(
          builder: (_) => AiExamSessionScreen(session: session),
        ),
      );
      final updated = await AiExamApiService.instance.fetchHistory();
      if (mounted) setState(() => _history = updated);
    } on AiExamEntitlementFailure catch (e) {
      if (!mounted) return;
      setState(() => _generating = false);
      _showUpgradeDialog(e.message);
    } on ApiFailure catch (e) {
      if (!mounted) return;
      setState(() => _generating = false);
      showCupertinoDialog<void>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Cillad'),
          content: Text(e.message),
          actions: [
            CupertinoDialogAction(
              child: const Text('OK'),
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      );
    }
  }

  Widget _segmentLabel(BuildContext context, String text, bool selected) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: selected ? CupertinoColors.white : AppColors.label(context),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProvider);
    final billing = ref.watch(billingProvider);
    final accent = AppColors.primary(context);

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
              // Intro Card
              IosCard(
                child: Row(
                  children: [
                    const AqoonleLogo(size: 46, radius: 13),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI Exam Generator',
                            style: AppTypography.headline(context),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${student.curriculum == 'somaliland' ? 'Somaliland' : 'Somalia'} · Fasal ${student.grade} · ${billing.planName}',
                            style: AppTypography.caption(context).copyWith(
                              color: accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s20),

              // Subject Picker
              Text('MAADDADA (SUBJECT)', style: AppTypography.caption(context)),
              const SizedBox(height: AppSpacing.s8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in _subjects)
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _subject = s);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: _subject == s
                              ? accent
                              : AppColors.cardBackground(context),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          border: Border.all(
                            color: _subject == s
                                ? accent
                                : AppColors.separator(context),
                            width: 0.7,
                          ),
                        ),
                        child: Text(
                          s,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: _subject == s
                                ? CupertinoColors.white
                                : AppColors.label(context),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.s20),

              // Optional Topic
              Text('MAWDUUCA / CUTUBKA (OPTIONAL)',
                  style: AppTypography.caption(context)),
              const SizedBox(height: AppSpacing.s8),
              CupertinoTextField(
                controller: _topicCtrl,
                placeholder: 'Tusaale: Cell Division ama Newton\'s Laws...',
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.separator(context),
                    width: 0.7,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s20),

              // Question Format
              Text('NOOCA SU’AALAHA', style: AppTypography.caption(context)),
              const SizedBox(height: AppSpacing.s8),
              SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<String>(
                  groupValue: _format,
                  backgroundColor: AppColors.cardBackground(context),
                  thumbColor: accent,
                  children: {
                    'mixed':
                        _segmentLabel(context, 'Mixed', _format == 'mixed'),
                    'mcq': _segmentLabel(context, 'MCQ', _format == 'mcq'),
                    'true_false': _segmentLabel(
                        context, 'Run/Been', _format == 'true_false'),
                    'short_answer': _segmentLabel(
                        context, 'Qoraal', _format == 'short_answer'),
                  },
                  onValueChanged: (v) {
                    if (v == null) return;
                    HapticFeedback.selectionClick();
                    setState(() => _format = v);
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.s20),

              // Difficulty
              Text('HEERKA ADKAANTA', style: AppTypography.caption(context)),
              const SizedBox(height: AppSpacing.s8),
              SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<String>(
                  groupValue: _difficulty,
                  backgroundColor: AppColors.cardBackground(context),
                  thumbColor: accent,
                  children: {
                    'easy':
                        _segmentLabel(context, 'Fudud', _difficulty == 'easy'),
                    'medium':
                        _segmentLabel(context, 'Dhex', _difficulty == 'medium'),
                    'hard':
                        _segmentLabel(context, 'Adag', _difficulty == 'hard'),
                  },
                  onValueChanged: (v) {
                    if (v == null) return;
                    HapticFeedback.selectionClick();
                    setState(() => _difficulty = v);
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.s20),

              // Count & Timer
              Text('TIRADA SU’AALAHA', style: AppTypography.caption(context)),
              const SizedBox(height: AppSpacing.s8),
              SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<int>(
                  groupValue: _count,
                  backgroundColor: AppColors.cardBackground(context),
                  thumbColor: accent,
                  children: {
                    5: _segmentLabel(context, '5', _count == 5),
                    10: _segmentLabel(context, '10', _count == 10),
                    15: _segmentLabel(context, '15', _count == 15),
                    20: _segmentLabel(context, '20', _count == 20),
                  },
                  onValueChanged: (v) {
                    if (v != null) {
                      HapticFeedback.selectionClick();
                      setState(() => _count = v);
                    }
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              Text('WAKHTIGA (DAQIIQADO)',
                  style: AppTypography.caption(context)),
              const SizedBox(height: AppSpacing.s8),
              SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<int>(
                  groupValue: _minutes,
                  backgroundColor: AppColors.cardBackground(context),
                  thumbColor: accent,
                  children: {
                    5: _segmentLabel(context, '5m', _minutes == 5),
                    10: _segmentLabel(context, '10m', _minutes == 10),
                    20: _segmentLabel(context, '20m', _minutes == 20),
                    30: _segmentLabel(context, '30m', _minutes == 30),
                  },
                  onValueChanged: (v) {
                    if (v != null) {
                      HapticFeedback.selectionClick();
                      setState(() => _minutes = v);
                    }
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.s24),

              SizedBox(
                width: double.infinity,
                child: IosPrimaryButton(
                  label: _generating
                      ? 'Diyaarinta Imtixaanka...'
                      : 'Bilow Imtixaanka',
                  isLoading: _generating,
                  onPressed: _generating ? null : _startExam,
                ),
              ),

              if (_history.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s24),
                IosGroupedSection(
                  header: 'IMTIXAANNADII HORE',
                  children: [
                    for (final h in _history)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${h.subject} (${h.questionCount} Qs)',
                                    style: AppTypography.body(context),
                                  ),
                                  if (h.topic != null && h.topic!.isNotEmpty)
                                    Text(
                                      h.topic!,
                                      style: AppTypography.caption(context),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              h.status == 'cancelled'
                                  ? 'Cancelled'
                                  : '${h.percent}% (${h.letterGrade ?? "-"})',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: h.status == 'cancelled'
                                    ? AppColors.destructive
                                    : AppColors.primary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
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
                onPressed: () => context.pop(),
              ),
              title: 'AI Exam Generator',
            ),
          ),
        ],
      ),
    );
  }
}
