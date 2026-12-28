import 'dart:math' as math;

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
import '../../../../shared/widgets/ios_grouped_card.dart';
import '../data/study_coach_provider.dart';
import 'achievement_poster_modal.dart';
import 'focus_session_screen.dart';
import 'study_onboarding_sheet.dart';

class StudyCoachScreen extends ConsumerStatefulWidget {
  const StudyCoachScreen({super.key});

  @override
  ConsumerState<StudyCoachScreen> createState() => _StudyCoachScreenState();
}

class _StudyCoachScreenState extends ConsumerState<StudyCoachScreen> {
  int _tab = 0; // 0=Maanta, 1=Jadwalka, 2=Horumarka

  void _openFocus(StudyPlanItemModel item, String? planId) {
    Navigator.of(context).push(
      CupertinoPageRoute(
        builder: (_) => FocusSessionScreen(item: item, planId: planId),
      ),
    );
  }

  Future<void> _copyReport(StudyDashboardStats stats, int rangeDays) async {
    final text = StringBuffer()
      ..writeln('📊 Aqoonle Study Report ($rangeDays maalmood)')
      ..writeln('• Exam Readiness: ${stats.readinessPercent}%')
      ..writeln('• Study Time: ${stats.totalMinutes} min')
      ..writeln('• Streak: ${stats.streakDays} maalmood')
      ..writeln('• On-Time Rate: ${stats.onTimePercent}%')
      ..writeln(
          '• Attendance: ${stats.onTimeCount} On-Time | ${stats.lateCount} Late | ${stats.earlyExitCount} Early | ${stats.missedCount} Missed')
      ..writeln('— Aqoonle: Baro faham, ha baran xafid.');
    await Clipboard.setData(ClipboardData(text: text.toString()));
    HapticFeedback.lightImpact();
    if (!mounted) return;
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Report La Koobiyeyey'),
        content: const Text(
          'Warbixinta waxbarashada waa la koobiyeyey — hadda waad u diri kartaa waalidka ama macallinka.',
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
    final state = ref.watch(studyCoachProvider);
    final notifier = ref.read(studyCoachProvider.notifier);
    final accent = AppColors.primary(context);
    final stats = state.computeStats();

    return CupertinoPageScaffold(
      backgroundColor: AppColors.background(context),
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Study Coach'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => showStudyPlanInterviewSheet(context),
          child: Icon(CupertinoIcons.add_circled_solid, color: accent),
        ),
      ),
      child: SafeArea(
        child: !state.loaded
            ? const Center(child: CupertinoActivityIndicator())
            : state.plans.isEmpty
                ? _buildEmptyState(context, accent)
                : Column(
                    children: [
                      // Multi-template switcher pills
                      SizedBox(
                        height: 50,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                          children: [
                            _planPill(
                              context,
                              label: 'All',
                              selected: state.activePlanFilterId == null,
                              onTap: () => notifier.setPlanFilter(null),
                            ),
                            const SizedBox(width: 8),
                            for (final p in state.plans) ...[
                              _planPill(
                                context,
                                label: p.title,
                                selected: state.activePlanFilterId == p.id,
                                onTap: () => notifier.setPlanFilter(p.id),
                              ),
                              const SizedBox(width: 8),
                            ],
                            _planPill(
                              context,
                              label: '+ Cusub',
                              selected: false,
                              onTap: () => showStudyPlanInterviewSheet(context),
                            ),
                          ],
                        ),
                      ),
                      // 3-segment view switcher
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                        child: SizedBox(
                          width: double.infinity,
                          child: CupertinoSlidingSegmentedControl<int>(
                            groupValue: _tab,
                            children: const {
                              0: Padding(
                                padding: EdgeInsets.symmetric(vertical: 6),
                                child: Text('Maanta',
                                    style: TextStyle(fontSize: 13.5)),
                              ),
                              1: Padding(
                                padding: EdgeInsets.symmetric(vertical: 6),
                                child: Text('Jadwalka',
                                    style: TextStyle(fontSize: 13.5)),
                              ),
                              2: Padding(
                                padding: EdgeInsets.symmetric(vertical: 6),
                                child: Text('Horumarka',
                                    style: TextStyle(fontSize: 13.5)),
                              ),
                            },
                            onValueChanged: (v) {
                              if (v != null) setState(() => _tab = v);
                            },
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(AppSpacing.s16),
                          children: [
                            if (_tab == 0)
                              _buildTodayTab(context, state, stats, accent)
                            else if (_tab == 1)
                              _buildTimetableTab(context, state, accent)
                            else
                              _buildDashboardTab(
                                  context, state, stats, accent, notifier),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, Color accent) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              CupertinoIcons.calendar_today,
              size: 34,
              color: accent,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Samee Jadwalkaaga Waxbarashada',
            style: AppTypography.title2(context),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Wareysi 90-ilbiriqsi ah kadib, Aqoonle wuxuu kuu samaynayaa jadwal ku habboon maalmahaaga (xitaa Khamiis & Jimce keliya), heerkaaga, iyo habka aad wax ku fahamto.',
            style: AppTypography.subhead(context),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          IosPrimaryButton(
            label: 'Bilow Study Plan',
            onPressed: () => showStudyPlanInterviewSheet(context),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayTab(
    BuildContext context,
    StudyCoachState state,
    StudyDashboardStats stats,
    Color accent,
  ) {
    final todayItems = state.todayItems;
    final todayIdx = StudyCoachState.somaliDayIndex(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Compact streak + readiness summary card
        IosCard(
          child: Row(
            children: [
              SizedBox(
                width: 62,
                height: 62,
                child: CustomPaint(
                  painter: _RingPainter(
                    percent: stats.readinessPercent / 100.0,
                    color: accent,
                    trackColor: AppColors.separator(context),
                  ),
                  child: Center(
                    child: Text(
                      '${stats.readinessPercent}%',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${kWeekDayFull[todayIdx]} · Readiness',
                      style: AppTypography.headline(context),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${stats.streakDays} maalmood streak · ${stats.totalMinutes} min waxbarasho',
                      style: AppTypography.footnote(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Weekly dot strip
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(7, (i) {
            final isToday = i == todayIdx;
            final hasLesson = state.filteredPlans
                .any((p) => p.items.any((it) => it.dayOfWeek == i));
            return Container(
              width: 42,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: isToday ? accent : AppColors.cardBackground(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isToday ? accent : AppColors.separator(context),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    kWeekDayShort[i],
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isToday
                          ? CupertinoColors.white
                          : AppColors.secondaryLabel(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: hasLesson
                          ? (isToday ? CupertinoColors.white : accent)
                          : CupertinoColors.transparent,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 20),
        Text('Casharrada Maanta', style: AppTypography.headline(context)),
        const SizedBox(height: 10),
        if (todayItems.isEmpty)
          IosCard(
            child: Column(
              children: [
                Text(
                  'Maanta waa maalin nasasho ama fasax ah.',
                  style: AppTypography.subhead(context),
                ),
                const SizedBox(height: 10),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => setState(() => _tab = 1),
                  child: Text(
                    'Eeg Jadwalka Todobaadka →',
                    style:
                        TextStyle(color: accent, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          )
        else
          for (final item in todayItems) ...[
            IosCard(
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(CupertinoIcons.book_fill, color: accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.subject,
                            style: AppTypography.headline(context)),
                        const SizedBox(height: 2),
                        Text(
                          '${item.startTime} · ${item.durationMinutes} min',
                          style: AppTypography.footnote(context),
                        ),
                      ],
                    ),
                  ),
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    color: accent,
                    borderRadius: BorderRadius.circular(12),
                    onPressed: () => _openFocus(
                      item,
                      state.activePlanFilterId ?? state.plans.first.id,
                    ),
                    child: const Text(
                      'Bilow',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: CupertinoColors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _buildTimetableTab(
    BuildContext context,
    StudyCoachState state,
    Color accent,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int day = 0; day < 7; day++) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 6),
            child: Text(
              kWeekDayFull[day],
              style: AppTypography.headline(context),
            ),
          ),
          Builder(
            builder: (_) {
              final items = <StudyPlanItemModel>[];
              for (final p in state.filteredPlans) {
                for (final it in p.items) {
                  if (it.dayOfWeek == day) items.add(it);
                }
              }
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Fasax / Nasasho',
                    style: AppTypography.footnote(context),
                  ),
                );
              }
              return Column(
                children: [
                  for (final it in items) ...[
                    IosCard(
                      onTap: () => _openFocus(
                        it,
                        state.activePlanFilterId ?? state.plans.first.id,
                      ),
                      child: Row(
                        children: [
                          Text(
                            it.startTime,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: accent,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(it.subject,
                                    style: AppTypography.headline(context)),
                                if (it.topic != null)
                                  Text(it.topic!,
                                      style: AppTypography.footnote(context)),
                              ],
                            ),
                          ),
                          Text(
                            '${it.durationMinutes}m',
                            style: AppTypography.footnote(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildDashboardTab(
    BuildContext context,
    StudyCoachState state,
    StudyDashboardStats stats,
    Color accent,
    StudyCoachNotifier notifier,
  ) {
    final maxMin = stats.dailyMinutes
        .fold<int>(20, (m, e) => math.max(m, e.value))
        .toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 7D / 28D / 90D range switcher
        CupertinoSlidingSegmentedControl<int>(
          groupValue: state.rangeDays,
          children: const {
            7: Text('7 Days'),
            28: Text('28 Days'),
            90: Text('90 Days'),
          },
          onValueChanged: (v) {
            if (v != null) notifier.setRangeDays(v);
          },
        ),
        const SizedBox(height: 16),
        // Big Readiness Ring Card
        IosCard(
          child: Column(
            children: [
              SizedBox(
                width: 132,
                height: 132,
                child: CustomPaint(
                  painter: _RingPainter(
                    percent: stats.readinessPercent / 100.0,
                    color: accent,
                    trackColor: AppColors.separator(context),
                    strokeWidth: 11,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${stats.readinessPercent}%',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text('Readiness',
                            style: AppTypography.caption(context)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${stats.totalMinutes} min · ${stats.onTimePercent}% On-Time · ${stats.streakDays}d Streak',
                style: AppTypography.footnote(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Attendance Accountability Grid
        Row(
          children: [
            Expanded(
              child: _metricBox(context, 'On Time', '${stats.onTimeCount}',
                  AppColors.success),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _metricBox(
                  context, 'Late', '${stats.lateCount}', AppColors.warning),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _metricBox(context, 'Early Exit',
                  '${stats.earlyExitCount}', const Color(0xFF0A84FF)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _metricBox(context, 'Missed', '${stats.missedCount}',
                  AppColors.destructive),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Study Activity Bar Chart
        IosCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Study Activity (min)',
                  style: AppTypography.headline(context)),
              const SizedBox(height: 14),
              SizedBox(
                height: 110,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: stats.dailyMinutes.map((entry) {
                    final h = (entry.value / maxMin) * 86;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              height: math.max(h, 4),
                              decoration: BoxDecoration(
                                color: entry.value > 0
                                    ? accent
                                    : AppColors.separator(context),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${entry.key.day}',
                              style: TextStyle(
                                fontSize: 9.5,
                                color: AppColors.tertiaryLabel(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Adaptive Coaching Insight & Calibration Card
        Builder(
          builder: (_) {
            final activePlan = state.filteredPlans.isNotEmpty
                ? state.filteredPlans.first
                : null;
            final insight = stats.totalMinutes == 0
                ? 'Bilow casharkaagii ugu horreeyay si Aqoonle u cabbiro qaabkaaga waxbarasho.'
                : stats.earlyExitCount >= 2
                    ? 'Waxaan aragnay inaad dhawr jeer hore uga baxday — yaree muddada casharka (25 min) si aad si raaxo leh u dhammayso.'
                    : stats.onTimePercent >= 80 && stats.avgQuizScore >= 75
                        ? 'Heer sare! Waxaad diyaar u tahay inaad qaaddo imtixaan ka adag si aad u sii xoogaysato.'
                        : stats.lateCount > 0
                            ? 'Waad dadaalaysaa — isku day inaad 15 daqiiqo ka hor is diyaariso digniinta koowaad markay soo dhacdo.'
                            : 'Horumar fiican! Sii wad joogtaynta si Readiness-kaagu kor ugu kaco.';
            final calBadge =
                (activePlan != null && activePlan.calibrationDays > 0)
                    ? 'Calibration Trial · ${activePlan.calibrationDays}d'
                    : 'Adaptive Coach';
            return IosCard(
              borderSide: BorderSide(
                color: accent.withValues(alpha: 0.35),
                width: 1.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(CupertinoIcons.sparkles, size: 17, color: accent),
                      const SizedBox(width: 6),
                      Text(
                        calBadge,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(insight, style: AppTypography.subhead(context)),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        // Plan-Linked Chat + Final Mastery Exam quick actions
        Row(
          children: [
            Expanded(
              child: IosCard(
                onTap: () => context.push(AppRoutes.chat),
                child: Column(
                  children: [
                    Icon(CupertinoIcons.chat_bubble_2_fill, color: accent),
                    const SizedBox(height: 6),
                    Text(
                      'Ask AI Coach',
                      style: AppTypography.footnote(context).copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: IosCard(
                onTap: () => context.push(AppRoutes.aiExam),
                child: Column(
                  children: [
                    Icon(CupertinoIcons.doc_checkmark_fill, color: accent),
                    const SizedBox(height: 6),
                    Text(
                      'Final Exam',
                      style: AppTypography.footnote(context).copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        IosPrimaryButton(
          label: 'View Achievement Poster',
          onPressed: () {
            final name = ref.read(studentProvider).name ?? '';
            final planTitle = state.filteredPlans.isNotEmpty
                ? state.filteredPlans.first.title
                : 'All Study Plans';
            showAchievementPosterModal(
              context,
              studentName: name,
              planTitle: planTitle,
              rangeDays: state.rangeDays,
              stats: stats,
            );
          },
        ),
        const SizedBox(height: 8),
        CupertinoButton(
          onPressed: () => _copyReport(stats, state.rangeDays),
          child: Text(
            'Copy Text Report (Waalid / Macallin)',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
        ),
      ],
    );
  }

  Widget _metricBox(
      BuildContext context, String label, String value, Color color) {
    return IosCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 10.5),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _planPill(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final accent = AppColors.primary(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? accent : AppColors.cardBackground(context),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? accent : AppColors.separator(context),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? CupertinoColors.white : AppColors.label(context),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double percent;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  _RingPainter({
    required this.percent,
    required this.color,
    required this.trackColor,
    this.strokeWidth = 6,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * percent.clamp(0.0, 1.0),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.percent != percent || old.color != color;
}
