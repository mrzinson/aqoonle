import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Days ordered in Somali school week: 0=Sat, 1=Sun, 2=Mon, 3=Tue, 4=Wed, 5=Thu, 6=Fri
const List<String> kWeekDayShort = [
  'Sab',
  'Axa',
  'Isn',
  'Sal',
  'Arb',
  'Kha',
  'Jim',
];

const List<String> kWeekDayFull = [
  'Sabti',
  'Axad',
  'Isniin',
  'Salaasa',
  'Arbaca',
  'Khamiis',
  'Jimce',
];

const List<String> kCoreSubjects = [
  'Physics',
  'Biology',
  'Chemistry',
  'Mathematics',
  'English',
  'Somali',
  'Islamic Studies',
  'Arabic',
  'History',
  'Geography',
];

class StudyPlanItemModel {
  final String id;
  final int dayOfWeek; // 0=Sat..6=Fri
  final String startTime; // "16:00"
  final int durationMinutes;
  final String subject;
  final String? topic;

  const StudyPlanItemModel({
    required this.id,
    required this.dayOfWeek,
    required this.startTime,
    required this.durationMinutes,
    required this.subject,
    this.topic,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'dayOfWeek': dayOfWeek,
        'startTime': startTime,
        'durationMinutes': durationMinutes,
        'subject': subject,
        'topic': topic,
      };

  factory StudyPlanItemModel.fromJson(Map<String, dynamic> j) =>
      StudyPlanItemModel(
        id: j['id'] as String? ??
            'item_${DateTime.now().microsecondsSinceEpoch}',
        dayOfWeek: (j['dayOfWeek'] as num?)?.toInt() ?? 0,
        startTime: j['startTime'] as String? ?? '16:00',
        durationMinutes: (j['durationMinutes'] as num?)?.toInt() ?? 40,
        subject: j['subject'] as String? ?? 'Physics',
        topic: j['topic'] as String?,
      );
}

class StudyPlanModel {
  final String id;
  final String title;
  final String templateKey;
  final int durationDays;
  final String
      learningStyle; // step_by_step | storyteller | visual | fast_track
  final String level; // beginner | intermediate | exam_ready
  final int calibrationDays; // 0 | 3 | 7
  final DateTime startDate;
  final DateTime endDate;
  final List<StudyPlanItemModel> items;

  const StudyPlanModel({
    required this.id,
    required this.title,
    required this.templateKey,
    required this.durationDays,
    required this.learningStyle,
    required this.level,
    required this.calibrationDays,
    required this.startDate,
    required this.endDate,
    required this.items,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'templateKey': templateKey,
        'durationDays': durationDays,
        'learningStyle': learningStyle,
        'level': level,
        'calibrationDays': calibrationDays,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'items': items.map((e) => e.toJson()).toList(),
      };

  factory StudyPlanModel.fromJson(Map<String, dynamic> j) => StudyPlanModel(
        id: j['id'] as String? ?? 'plan_1',
        title: j['title'] as String? ?? 'Study Plan',
        templateKey: j['templateKey'] as String? ?? 'custom',
        durationDays: (j['durationDays'] as num?)?.toInt() ?? 30,
        learningStyle: j['learningStyle'] as String? ?? 'step_by_step',
        level: j['level'] as String? ?? 'intermediate',
        calibrationDays: (j['calibrationDays'] as num?)?.toInt() ?? 0,
        startDate: DateTime.tryParse(j['startDate'] as String? ?? '') ??
            DateTime.now(),
        endDate: DateTime.tryParse(j['endDate'] as String? ?? '') ??
            DateTime.now().add(const Duration(days: 30)),
        items: (j['items'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(StudyPlanItemModel.fromJson)
            .toList(),
      );
}

class StudySessionLog {
  final String id;
  final String? planId;
  final String? itemId;
  final String subject;
  final int scheduledMinutes;
  final int actualSeconds;
  final String attendanceStatus; // on_time | late | early_exit | missed
  final int? quizScore;
  final bool mastered;
  final DateTime createdAt;

  const StudySessionLog({
    required this.id,
    this.planId,
    this.itemId,
    required this.subject,
    required this.scheduledMinutes,
    required this.actualSeconds,
    required this.attendanceStatus,
    this.quizScore,
    required this.mastered,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'planId': planId,
        'itemId': itemId,
        'subject': subject,
        'scheduledMinutes': scheduledMinutes,
        'actualSeconds': actualSeconds,
        'attendanceStatus': attendanceStatus,
        'quizScore': quizScore,
        'mastered': mastered,
        'createdAt': createdAt.toIso8601String(),
      };

  factory StudySessionLog.fromJson(Map<String, dynamic> j) => StudySessionLog(
        id: j['id'] as String? ?? 'sess_1',
        planId: j['planId'] as String?,
        itemId: j['itemId'] as String?,
        subject: j['subject'] as String? ?? 'Physics',
        scheduledMinutes: (j['scheduledMinutes'] as num?)?.toInt() ?? 40,
        actualSeconds: (j['actualSeconds'] as num?)?.toInt() ?? 0,
        attendanceStatus: j['attendanceStatus'] as String? ?? 'on_time',
        quizScore: (j['quizScore'] as num?)?.toInt(),
        mastered: j['mastered'] as bool? ?? false,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}

class StudyDashboardStats {
  final int totalMinutes;
  final int streakDays;
  final int onTimePercent;
  final int avgQuizScore;
  final int readinessPercent;
  final int onTimeCount;
  final int lateCount;
  final int earlyExitCount;
  final int missedCount;
  final List<MapEntry<DateTime, int>> dailyMinutes;
  final Map<String, int> subjectScores;

  const StudyDashboardStats({
    required this.totalMinutes,
    required this.streakDays,
    required this.onTimePercent,
    required this.avgQuizScore,
    required this.readinessPercent,
    required this.onTimeCount,
    required this.lateCount,
    required this.earlyExitCount,
    required this.missedCount,
    required this.dailyMinutes,
    required this.subjectScores,
  });
}

class StudyCoachState {
  final List<StudyPlanModel> plans;
  final List<StudySessionLog> sessions;
  final String? activePlanFilterId; // null => All
  final int rangeDays; // 7 | 28 | 90
  final bool loaded;

  const StudyCoachState({
    this.plans = const [],
    this.sessions = const [],
    this.activePlanFilterId,
    this.rangeDays = 7,
    this.loaded = false,
  });

  StudyCoachState copyWith({
    List<StudyPlanModel>? plans,
    List<StudySessionLog>? sessions,
    String? activePlanFilterId,
    bool clearPlanFilter = false,
    int? rangeDays,
    bool? loaded,
  }) {
    return StudyCoachState(
      plans: plans ?? this.plans,
      sessions: sessions ?? this.sessions,
      activePlanFilterId: clearPlanFilter
          ? null
          : (activePlanFilterId ?? this.activePlanFilterId),
      rangeDays: rangeDays ?? this.rangeDays,
      loaded: loaded ?? this.loaded,
    );
  }

  /// Convert Dart weekday (1=Mon..7=Sun) to Somali index (0=Sat..6=Fri)
  static int somaliDayIndex(DateTime date) {
    switch (date.weekday) {
      case DateTime.saturday:
        return 0;
      case DateTime.sunday:
        return 1;
      case DateTime.monday:
        return 2;
      case DateTime.tuesday:
        return 3;
      case DateTime.wednesday:
        return 4;
      case DateTime.thursday:
        return 5;
      case DateTime.friday:
        return 6;
      default:
        return 0;
    }
  }

  List<StudyPlanModel> get filteredPlans => activePlanFilterId == null
      ? plans
      : plans.where((p) => p.id == activePlanFilterId).toList();

  List<StudyPlanItemModel> get todayItems {
    final idx = somaliDayIndex(DateTime.now());
    final list = <StudyPlanItemModel>[];
    for (final p in filteredPlans) {
      for (final item in p.items) {
        if (item.dayOfWeek == idx) list.add(item);
      }
    }
    list.sort((a, b) => a.startTime.compareTo(b.startTime));
    return list;
  }

  StudyDashboardStats computeStats() {
    final cutoff = DateTime.now().subtract(Duration(days: rangeDays));
    final scoped = sessions.where((s) {
      if (s.createdAt.isBefore(cutoff)) return false;
      if (activePlanFilterId != null && s.planId != activePlanFilterId) {
        return false;
      }
      return true;
    }).toList();

    int onTime = 0, late = 0, early = 0, missed = 0, totalSec = 0;
    final scores = <int>[];
    final bySubject = <String, List<int>>{};
    final byDate = <String, int>{};
    final activeDays = <String>{};

    for (final s in scoped) {
      totalSec += s.actualSeconds;
      switch (s.attendanceStatus) {
        case 'late':
          late++;
          break;
        case 'early_exit':
          early++;
          break;
        case 'missed':
          missed++;
          break;
        default:
          onTime++;
      }
      final key =
          '${s.createdAt.year}-${s.createdAt.month.toString().padLeft(2, '0')}-${s.createdAt.day.toString().padLeft(2, '0')}';
      byDate[key] = (byDate[key] ?? 0) + (s.actualSeconds ~/ 60);
      if (s.attendanceStatus != 'missed') activeDays.add(key);
      if (s.quizScore != null) {
        scores.add(s.quizScore!);
        bySubject.putIfAbsent(s.subject, () => []).add(s.quizScore!);
      }
    }

    final total = scoped.length;
    final onTimePct = total == 0 ? 0 : ((onTime / total) * 100).round();
    final avgQuiz = scores.isEmpty
        ? 0
        : (scores.reduce((a, b) => a + b) / scores.length).round();
    final readiness =
        total == 0 ? 0 : (avgQuiz * 0.65 + onTimePct * 0.35).round();

    int streak = 0;
    final now = DateTime.now();
    for (int i = 0; i < rangeDays; i++) {
      final d = now.subtract(Duration(days: i));
      final k =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      if (activeDays.contains(k)) {
        streak++;
      } else if (i > 0) {
        break;
      }
    }

    final dailyCount = math.min(rangeDays, 14);
    final daily = <MapEntry<DateTime, int>>[];
    for (int i = dailyCount - 1; i >= 0; i--) {
      final d =
          DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      final k =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      daily.add(MapEntry(d, byDate[k] ?? 0));
    }

    final subjectScores = <String, int>{};
    for (final e in bySubject.entries) {
      subjectScores[e.key] =
          (e.value.reduce((a, b) => a + b) / e.value.length).round();
    }

    return StudyDashboardStats(
      totalMinutes: totalSec ~/ 60,
      streakDays: streak,
      onTimePercent: onTimePct,
      avgQuizScore: avgQuiz,
      readinessPercent: readiness,
      onTimeCount: onTime,
      lateCount: late,
      earlyExitCount: early,
      missedCount: missed,
      dailyMinutes: daily,
      subjectScores: subjectScores,
    );
  }
}

class StudyCoachNotifier extends StateNotifier<StudyCoachState> {
  static const _plansKey = 'aqoonle_study_plans_v1';
  static const _sessionsKey = 'aqoonle_study_sessions_v1';

  StudyCoachNotifier() : super(const StudyCoachState()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawPlans = prefs.getString(_plansKey);
      final rawSessions = prefs.getString(_sessionsKey);
      final plans = rawPlans == null
          ? <StudyPlanModel>[]
          : (jsonDecode(rawPlans) as List<dynamic>)
              .whereType<Map<String, dynamic>>()
              .map(StudyPlanModel.fromJson)
              .toList();
      final sessions = rawSessions == null
          ? <StudySessionLog>[]
          : (jsonDecode(rawSessions) as List<dynamic>)
              .whereType<Map<String, dynamic>>()
              .map(StudySessionLog.fromJson)
              .toList();
      state = state.copyWith(plans: plans, sessions: sessions, loaded: true);
    } catch (_) {
      state = state.copyWith(loaded: true);
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _plansKey,
        jsonEncode(state.plans.map((e) => e.toJson()).toList()),
      );
      await prefs.setString(
        _sessionsKey,
        jsonEncode(state.sessions.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  void setPlanFilter(String? planId) {
    state = planId == null
        ? state.copyWith(clearPlanFilter: true)
        : state.copyWith(activePlanFilterId: planId);
  }

  void setRangeDays(int days) {
    state = state.copyWith(rangeDays: days);
  }

  Future<void> addPlan(StudyPlanModel plan) async {
    state = state.copyWith(
      plans: [plan, ...state.plans],
      activePlanFilterId: plan.id,
    );
    await _save();
  }

  Future<void> deletePlan(String planId) async {
    final next = state.plans.where((p) => p.id != planId).toList();
    state = state.copyWith(
      plans: next,
      clearPlanFilter: state.activePlanFilterId == planId,
    );
    await _save();
  }

  Future<StudySessionLog> logSession({
    required String? planId,
    required String? itemId,
    required String subject,
    required int scheduledMinutes,
    required int actualSeconds,
    int delayMinutes = 0,
    bool missed = false,
    int? quizScore,
  }) async {
    final String status;
    if (missed) {
      status = 'missed';
    } else if (actualSeconds < (scheduledMinutes * 60 * 0.8)) {
      status = 'early_exit';
    } else if (delayMinutes > 10) {
      status = 'late';
    } else {
      status = 'on_time';
    }
    final mastered = (quizScore != null && quizScore >= 70 && !missed);
    final log = StudySessionLog(
      id: 'sess_${DateTime.now().microsecondsSinceEpoch}',
      planId: planId,
      itemId: itemId,
      subject: subject,
      scheduledMinutes: scheduledMinutes,
      actualSeconds: actualSeconds,
      attendanceStatus: status,
      quizScore: quizScore,
      mastered: mastered,
      createdAt: DateTime.now(),
    );
    state = state.copyWith(sessions: [log, ...state.sessions]);
    await _save();
    return log;
  }

  /// Auto-generates a smart personalized weekly plan from the adaptive interview.
  StudyPlanModel buildAdaptivePlan({
    required String title,
    required List<int> selectedDays,
    required List<String> weakSubjects,
    required String startTime,
    required int sessionMinutes,
    required int durationDays,
    required String learningStyle,
    required String level,
    required int calibrationDays,
    String templateKey = 'adaptive_custom',
  }) {
    final days = selectedDays.isEmpty ? [0, 1, 2, 3, 4] : selectedDays;
    final pool = weakSubjects.isEmpty
        ? ['Physics', 'Mathematics', 'Biology']
        : weakSubjects;
    final items = <StudyPlanItemModel>[];
    for (int i = 0; i < days.length; i++) {
      final subj = pool[i % pool.length];
      items.add(
        StudyPlanItemModel(
          id: 'it_${DateTime.now().microsecondsSinceEpoch}_$i',
          dayOfWeek: days[i],
          startTime: startTime,
          durationMinutes: sessionMinutes,
          subject: subj,
          topic: level == 'exam_ready'
              ? 'Past Paper & Weak Topic Review'
              : level == 'beginner'
                  ? 'Core Foundations · Step-by-Step'
                  : 'Chapter Focus & Practice',
        ),
      );
    }
    final now = DateTime.now();
    return StudyPlanModel(
      id: 'plan_${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim().isEmpty ? 'My Study Plan' : title.trim(),
      templateKey: templateKey,
      durationDays: durationDays,
      learningStyle: learningStyle,
      level: level,
      calibrationDays: calibrationDays,
      startDate: now,
      endDate: now.add(Duration(days: durationDays)),
      items: items,
    );
  }
}

final studyCoachProvider =
    StateNotifierProvider<StudyCoachNotifier, StudyCoachState>(
  (ref) => StudyCoachNotifier(),
);
