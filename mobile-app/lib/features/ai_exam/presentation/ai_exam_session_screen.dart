import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/aqoonle_logo.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../../billing/presentation/billing_provider.dart';
import '../data/ai_exam_api_service.dart';
import '../domain/ai_exam_models.dart';
import 'ai_exam_result_screen.dart';

class AiExamSessionScreen extends ConsumerStatefulWidget {
  final AiExamSession session;

  const AiExamSessionScreen({super.key, required this.session});

  @override
  ConsumerState<AiExamSessionScreen> createState() =>
      _AiExamSessionScreenState();
}

class _AiExamSessionScreenState extends ConsumerState<AiExamSessionScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  final Map<String, String> _answers = {};
  final TextEditingController _shortCtrl = TextEditingController();

  Timer? _countdownTimer;
  late int _secondsRemaining;
  late int _totalSeconds;

  bool _isGrading = false;
  bool _isCancelled = false;
  bool _isFinished = false;
  int _gradingStepIndex = 0;
  Timer? _gradingStepTimer;

  static const _gradingSteps = [
    'Hubinta jawaabahaaga...',
    'Saxidda imtixaanka (AI)...',
    'Xisaabinta dhibcaha & darajada...',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _totalSeconds = widget.session.durationMinutes * 60;
    _secondsRemaining = _totalSeconds;
    _startTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _gradingStepTimer?.cancel();
    _shortCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Immediate exam cancellation if student leaves the app to prevent cheating
    if (!_isFinished &&
        !_isGrading &&
        !_isCancelled &&
        state == AppLifecycleState.paused) {
      _cancelExamNow();
    }
  }

  void _startTimer() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _isFinished || _isGrading || _isCancelled) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
        _submitExam();
      } else {
        setState(() => _secondsRemaining -= 1);
        if (_secondsRemaining == 30) {
          HapticFeedback.heavyImpact();
        }
      }
    });
  }

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _confirmQuitDialog() async {
    if (_isGrading || _isCancelled || _isFinished) return;
    final shouldQuit = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Ma hubtaa inaad baxdo?'),
        content: const Text(
          'Haddii aad imtixaanka ka baxdo hadda, imtixaankaagu wuu burayaa (Cancel) wax dhibco ahna laguu qiimayn maayo.',
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Sii wad'),
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Quit & Cancel'),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (shouldQuit == true) {
      await _cancelExamNow();
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _cancelExamNow() async {
    if (_isCancelled || _isFinished) return;
    _countdownTimer?.cancel();
    setState(() => _isCancelled = true);
    await AiExamApiService.instance.cancelExam(widget.session.id);
  }

  void _syncShortController() {
    final q = widget.session.questions[_currentIndex];
    _shortCtrl.text = _answers['${q.number}'] ?? '';
  }

  Future<void> _submitExam() async {
    if (_isGrading || _isCancelled || _isFinished) return;
    _countdownTimer?.cancel();
    setState(() {
      _isGrading = true;
      _gradingStepIndex = 0;
    });
    _gradingStepTimer =
        Timer.periodic(const Duration(milliseconds: 1100), (timer) {
      if (!mounted || !_isGrading) {
        timer.cancel();
        return;
      }
      setState(() {
        _gradingStepIndex = (_gradingStepIndex + 1) % _gradingSteps.length;
      });
    });

    try {
      final elapsed =
          (_totalSeconds - _secondsRemaining).clamp(0, _totalSeconds);
      final result = await AiExamApiService.instance.submitExam(
        examId: widget.session.id,
        answers: _answers,
        timeSpentSeconds: elapsed,
      );
      _gradingStepTimer?.cancel();
      _isFinished = true;
      ref.read(billingProvider.notifier).refresh();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        CupertinoPageRoute<void>(
          builder: (_) => AiExamResultScreen(result: result),
        ),
      );
    } catch (e) {
      _gradingStepTimer?.cancel();
      if (!mounted) return;
      setState(() => _isGrading = false);
      showCupertinoDialog<void>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title: const Text('Khalad ayaa dhacay'),
          content: Text(e.toString()),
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

  @override
  Widget build(BuildContext context) {
    if (_isCancelled) {
      return CupertinoPageScaffold(
        backgroundColor: AppColors.background(context),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: IosCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    CupertinoIcons.xmark_octagon_fill,
                    size: 48,
                    color: AppColors.destructive,
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  Text(
                    'Imtixaanka Waa La Joojiyay',
                    style: AppTypography.title2(context),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Waxaad ka baxday shaashadda imtixaanka, sidaas darteed imtixaankaaga waa la joojiyay (0 dhibcood).',
                    style: AppTypography.subhead(context),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.s20),
                  SizedBox(
                    width: double.infinity,
                    child: IosPrimaryButton(
                      label: 'Ku Noqo',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_isGrading) {
      return CupertinoPageScaffold(
        backgroundColor: AppColors.background(context),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AqoonleLogo(size: 72, radius: 20),
                const SizedBox(height: AppSpacing.s24),
                const CupertinoActivityIndicator(radius: 14),
                const SizedBox(height: AppSpacing.s16),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    _gradingSteps[_gradingStepIndex],
                    key: ValueKey(_gradingStepIndex),
                    style: AppTypography.headline(context),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Fadlan sug inta natiijadaada la diyaarinayo...',
                  style: AppTypography.subhead(context),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final q = widget.session.questions[_currentIndex];
    final accent = AppColors.primary(context);
    final selected = _answers['${q.number}'] ?? '';
    final timerColor = _secondsRemaining <= 30
        ? AppColors.destructive
        : (_secondsRemaining <= 120 ? AppColors.warning : accent);
    final progress =
        (_currentIndex + 1) / widget.session.questions.length.clamp(1, 100);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmQuitDialog();
      },
      child: CupertinoPageScaffold(
        backgroundColor: AppColors.background(context),
        child: SafeArea(
          child: Column(
            children: [
              // Top Focus Bar: Quit button + Progress + Live Countdown Timer
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16,
                  AppSpacing.s12,
                  AppSpacing.s16,
                  AppSpacing.s8,
                ),
                child: Row(
                  children: [
                    CupertinoButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      color: AppColors.cardBackground(context),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                      onPressed: _confirmQuitDialog,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.xmark,
                            size: 14,
                            color: AppColors.destructive,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Quit',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.destructive,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            '${_currentIndex + 1} / ${widget.session.questions.length}',
                            style: AppTypography.caption(context).copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusPill),
                            child: Container(
                              height: 5,
                              color: AppColors.separator(context),
                              child: FractionallySizedBox(
                                alignment: AlignmentDirectional.centerStart,
                                widthFactor: progress,
                                child: Container(color: accent),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: timerColor.withValues(alpha: 0.14),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(CupertinoIcons.timer,
                              size: 14, color: timerColor),
                          const SizedBox(width: 5),
                          Text(
                            _formatTime(_secondsRemaining),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: timerColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  children: [
                    IosCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  q.sourceLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.s12),
                          Text(
                            q.question,
                            style: AppTypography.title2(context).copyWith(
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    if (q.type == 'short_answer')
                      CupertinoTextField(
                        controller: _shortCtrl,
                        minLines: 4,
                        maxLines: 7,
                        placeholder: 'Halkan ku qor jawaabtaada...',
                        padding: const EdgeInsets.all(AppSpacing.s16),
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.separator(context),
                            width: 0.7,
                          ),
                        ),
                        onChanged: (val) => _answers['${q.number}'] = val,
                      )
                    else
                      for (final opt in q.options) ...[
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _answers['${q.number}'] = opt);
                          },
                          child: Container(
                            margin:
                                const EdgeInsets.only(bottom: AppSpacing.s12),
                            padding: const EdgeInsets.all(AppSpacing.s16),
                            decoration: BoxDecoration(
                              color: selected == opt
                                  ? accent.withValues(alpha: 0.14)
                                  : AppColors.cardBackground(context),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: selected == opt
                                    ? accent
                                    : AppColors.separator(context),
                                width: selected == opt ? 1.4 : 0.7,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  selected == opt
                                      ? CupertinoIcons.checkmark_circle_fill
                                      : CupertinoIcons.circle,
                                  color: selected == opt
                                      ? accent
                                      : AppColors.secondaryLabel(context),
                                  size: 21,
                                ),
                                const SizedBox(width: AppSpacing.s12),
                                Expanded(
                                  child: Text(
                                    opt,
                                    style: AppTypography.body(context).copyWith(
                                      fontWeight: selected == opt
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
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

              // Bottom Prev / Next / Submit Controls
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16,
                  AppSpacing.s8,
                  AppSpacing.s16,
                  AppSpacing.s16,
                ),
                child: Row(
                  children: [
                    if (_currentIndex > 0)
                      Expanded(
                        child: CupertinoButton(
                          color: AppColors.cardBackground(context),
                          borderRadius: BorderRadius.circular(14),
                          onPressed: () {
                            setState(() {
                              _currentIndex -= 1;
                              _syncShortController();
                            });
                          },
                          child: Text(
                            'Hore',
                            style: TextStyle(color: AppColors.label(context)),
                          ),
                        ),
                      ),
                    if (_currentIndex > 0)
                      const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      flex: 2,
                      child: IosPrimaryButton(
                        label:
                            _currentIndex < widget.session.questions.length - 1
                                ? 'Su’aasha Xigta'
                                : 'Dhammaystir & Sax ✓',
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          if (_currentIndex <
                              widget.session.questions.length - 1) {
                            setState(() {
                              _currentIndex += 1;
                              _syncShortController();
                            });
                          } else {
                            _submitExam();
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
