import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/ios_buttons.dart';
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../data/study_coach_provider.dart';

Future<void> showStudyPlanInterviewSheet(BuildContext context) async {
  await showCupertinoModalPopup<void>(
    context: context,
    builder: (_) => const _StudyInterviewSheet(),
  );
}

class _StudyInterviewSheet extends ConsumerStatefulWidget {
  const _StudyInterviewSheet();

  @override
  ConsumerState<_StudyInterviewSheet> createState() =>
      _StudyInterviewSheetState();
}

class _StudyInterviewSheetState extends ConsumerState<_StudyInterviewSheet> {
  int _step = 0; // 0..3
  String _templateKey = 'form4_exam_prep';
  String _title = 'Form 4 Exam Prep';
  final Set<int> _days = {0, 1, 2, 3, 4}; // Sat-Wed default
  final Set<String> _subjects = {'Physics', 'Mathematics', 'Biology'};
  String _startTime = '16:00';
  int _sessionMinutes = 40;
  int _durationDays = 30;
  String _learningStyle = 'step_by_step';
  String _level = 'intermediate';
  int _calibrationDays = 7;

  void _pickTemplate(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      _templateKey = key;
      if (key == 'form4_exam_prep') {
        _title = 'Form 4 Exam Prep';
        _days
          ..clear()
          ..addAll([0, 1, 2, 3, 4]);
        _durationDays = 45;
        _sessionMinutes = 40;
        _level = 'exam_ready';
      } else if (key == 'weekend_revision') {
        _title = 'Khamiis & Jimce Focus';
        _days
          ..clear()
          ..addAll([5, 6]);
        _durationDays = 30;
        _sessionMinutes = 60;
        _level = 'intermediate';
      } else if (key == 'catch_up_14') {
        _title = 'Catch-Up Sprint';
        _days
          ..clear()
          ..addAll([0, 1, 2, 3, 4, 5]);
        _durationDays = 14;
        _sessionMinutes = 25;
        _level = 'beginner';
      } else {
        _title = 'My Study Plan';
      }
    });
  }

  Future<void> _finish() async {
    HapticFeedback.mediumImpact();
    final notifier = ref.read(studyCoachProvider.notifier);
    final plan = notifier.buildAdaptivePlan(
      title: _title,
      selectedDays: _days.toList()..sort(),
      weakSubjects: _subjects.toList(),
      startTime: _startTime,
      sessionMinutes: _sessionMinutes,
      durationDays: _durationDays,
      learningStyle: _learningStyle,
      level: _level,
      calibrationDays: _calibrationDays,
      templateKey: _templateKey,
    );
    await notifier.addPlan(plan);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bg = AppColors.background(context);
    final accent = AppColors.primary(context);

    return Container(
      height: MediaQuery.of(context).size.height * 0.86,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.tertiaryLabel(context).withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  if (_step > 0)
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(36, 36),
                      onPressed: () => setState(() => _step--),
                      child: Icon(CupertinoIcons.back, color: accent),
                    )
                  else
                    const SizedBox(width: 36),
                  Expanded(
                    child: Text(
                      'Study Plan Setup (${_step + 1}/4)',
                      textAlign: TextAlign.center,
                      style: AppTypography.headline(context),
                    ),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(36, 36),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Icon(
                      CupertinoIcons.xmark_circle_fill,
                      color: AppColors.tertiaryLabel(context),
                    ),
                  ),
                ],
              ),
            ),
            // Progress bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 4,
                  child: Stack(
                    children: [
                      Container(color: AppColors.separator(context)),
                      FractionallySizedBox(
                        widthFactor: (_step + 1) / 4,
                        child: Container(color: accent),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.s20),
                child: _buildStep(context, accent),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: IosPrimaryButton(
                label: _step == 3 ? 'Samee Jadwalkayga' : 'Sii soco',
                onPressed: () {
                  if (_step < 3) {
                    setState(() => _step++);
                  } else {
                    _finish();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(BuildContext context, Color accent) {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dooro Template', style: AppTypography.title2(context)),
            const SizedBox(height: 6),
            Text(
              'Bilow template diyaar ah ama samee jadwal adiga kuu gaar ah.',
              style: AppTypography.subhead(context),
            ),
            const SizedBox(height: 18),
            _templateTile(
              context,
              keyId: 'form4_exam_prep',
              title: 'Form 4 Exam Prep',
              subtitle: 'Sabti–Arbaca · 45 maalmood · 40 daqiiqo',
              icon: CupertinoIcons.doc_checkmark_fill,
            ),
            const SizedBox(height: 10),
            _templateTile(
              context,
              keyId: 'weekend_revision',
              title: 'Khamiis & Jimce Focus',
              subtitle: 'Fasax keliya (2 maalmood) · 60 daqiiqo',
              icon: CupertinoIcons.sun_max_fill,
            ),
            const SizedBox(height: 10),
            _templateTile(
              context,
              keyId: 'catch_up_14',
              title: 'Catch-Up Sprint (14 Days)',
              subtitle: 'Fudud · 25 daqiiqo oo degdeg ah',
              icon: CupertinoIcons.bolt_fill,
            ),
            const SizedBox(height: 10),
            _templateTile(
              context,
              keyId: 'custom',
              title: 'Custom Timetable',
              subtitle: 'Adigaa dooranaya maalmaha & waqtiga',
              icon: CupertinoIcons.slider_horizontal_3,
            ),
          ],
        );

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Maalmaha & Waqtiga', style: AppTypography.title2(context)),
            const SizedBox(height: 6),
            Text(
              'Dooro maalmaha aad wax akhrisan karto (xitaa Khamiis & Jimce keliya).',
              style: AppTypography.subhead(context),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(7, (i) {
                final selected = _days.contains(i);
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (selected && _days.length > 1) {
                        _days.remove(i);
                      } else {
                        _days.add(i);
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color:
                          selected ? accent : AppColors.cardBackground(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? accent : AppColors.separator(context),
                      ),
                    ),
                    child: Text(
                      kWeekDayFull[i],
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? CupertinoColors.white
                            : AppColors.label(context),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 22),
            Text('Saacadda Bilowga', style: AppTypography.headline(context)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['07:00', '15:30', '16:00', '19:00', '20:30']
                  .map(
                    (t) => _choiceChip(
                      context,
                      label: t,
                      selected: _startTime == t,
                      onTap: () => setState(() => _startTime = t),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 22),
            Text('Muddada Casharka', style: AppTypography.headline(context)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [25, 40, 60]
                  .map(
                    (m) => _choiceChip(
                      context,
                      label: '$m min',
                      selected: _sessionMinutes == m,
                      onTap: () => setState(() => _sessionMinutes = m),
                    ),
                  )
                  .toList(),
            ),
          ],
        );

      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Maaddooyinka Aad Xooga Saarayso',
                style: AppTypography.title2(context)),
            const SizedBox(height: 6),
            Text(
              'Dooro maaddooyinka aad ku liidato ama aad rabto inaad horumariso.',
              style: AppTypography.subhead(context),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kCoreSubjects.map((s) {
                final selected = _subjects.contains(s);
                return _choiceChip(
                  context,
                  label: s,
                  selected: selected,
                  onTap: () {
                    setState(() {
                      if (selected && _subjects.length > 1) {
                        _subjects.remove(s);
                      } else {
                        _subjects.add(s);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 22),
            Text('Muddada Qorshaha (End Date)',
                style: AppTypography.headline(context)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [14, 30, 45, 60]
                  .map(
                    (d) => _choiceChip(
                      context,
                      label: '$d maalmood',
                      selected: _durationDays == d,
                      onTap: () => setState(() => _durationDays = d),
                    ),
                  )
                  .toList(),
            ),
          ],
        );

      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Habka Waxbarashadaada', style: AppTypography.title2(context)),
            const SizedBox(height: 6),
            Text(
              'Aqoonle wuxuu la qabsanayaa heerkaaga & qaabka aad ugu fahamto.',
              style: AppTypography.subhead(context),
            ),
            const SizedBox(height: 16),
            Text('Heerkaaga Hadda', style: AppTypography.headline(context)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ('beginner', 'Hadda Bilow'),
                ('intermediate', 'Dhex-dhexaad'),
                ('exam_ready', 'Imtixaan u Diyaar'),
              ]
                  .map(
                    (pair) => _choiceChip(
                      context,
                      label: pair.$2,
                      selected: _level == pair.$1,
                      onTap: () => setState(() => _level = pair.$1),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 20),
            Text('Qaabka Sharaxaadda', style: AppTypography.headline(context)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ('step_by_step', 'Tallaabo-tallaabo'),
                ('storyteller', 'Sheeko & Tusaale'),
                ('visual', 'Sawirro & Jaantus'),
                ('fast_track', 'Degdeg & Imtixaan'),
              ]
                  .map(
                    (pair) => _choiceChip(
                      context,
                      label: pair.$2,
                      selected: _learningStyle == pair.$1,
                      onTap: () => setState(() => _learningStyle = pair.$1),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 20),
            Text('Tijaabada Calibration-ka AI',
                style: AppTypography.headline(context)),
            const SizedBox(height: 6),
            Text(
              'Muddo kooban AI-gu wuxuu eegayaa qaabkaaga si uu jadwalka ula jaanqaado.',
              style: AppTypography.footnote(context),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                (0, 'Skip'),
                (3, '3 Maalmood'),
                (7, '7 Maalmood'),
              ]
                  .map(
                    (pair) => _choiceChip(
                      context,
                      label: pair.$2,
                      selected: _calibrationDays == pair.$1,
                      onTap: () => setState(() => _calibrationDays = pair.$1),
                    ),
                  )
                  .toList(),
            ),
          ],
        );
    }
  }

  Widget _templateTile(
    BuildContext context, {
    required String keyId,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final selected = _templateKey == keyId;
    final accent = AppColors.primary(context);
    return IosCard(
      backgroundColor: selected
          ? accent.withValues(alpha: 0.12)
          : AppColors.cardBackground(context),
      borderSide: BorderSide(
        color: selected ? accent : AppColors.separator(context),
        width: selected ? 1.6 : 0.6,
      ),
      onTap: () => _pickTemplate(keyId),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.headline(context)),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTypography.footnote(context)),
              ],
            ),
          ),
          Icon(
            selected
                ? CupertinoIcons.checkmark_circle_fill
                : CupertinoIcons.circle,
            color: selected ? accent : AppColors.tertiaryLabel(context),
            size: 22,
          ),
        ],
      ),
    );
  }

  Widget _choiceChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final accent = AppColors.primary(context);
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? accent : AppColors.cardBackground(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? accent : AppColors.separator(context),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: selected ? CupertinoColors.white : AppColors.label(context),
          ),
        ),
      ),
    );
  }
}
