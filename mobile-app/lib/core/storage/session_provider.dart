import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../network/auth_api_service.dart';

class ChatThreadSummary {
  final String id;
  final String title;

  const ChatThreadSummary({
    required this.id,
    required this.title,
  });

  ChatThreadSummary copyWith({String? title}) {
    return ChatThreadSummary(
      id: id,
      title: title ?? this.title,
    );
  }
}

class StudentState {
  final String? phone;
  final String? email;
  final String? name;
  final String curriculum; // "somaliland" or "somalia_federal"
  final String? state; // "puntland", "banaadir", etc.
  final int grade; // 1 - 12
  final int? age;
  final bool acceptedTerms;
  final String language; // "en" (default) or "so"
  final bool isLoggedIn;
  final bool textbooksOnly;
  final String activeSubject;
  final Brightness? brightnessOverride; // null = follow system
  final int dailyQueriesUsed;
  final int dailyQueriesLimit;
  final bool hapticsEnabled;
  final bool notificationsEnabled;
  final bool examCountdownEnabled;
  final bool newBooksAlertEnabled;
  final bool appLockEnabled;
  final int appLockTimeoutSeconds; // 0 = Immediately, 60 = 1 min, 300 = 5 min
  final String? appLockPin;
  final bool improveModelData;
  final double cachedMb;
  final List<String> downloadedBookIds;
  final List<ChatThreadSummary> threads;
  final String activeThreadId;

  const StudentState({
    this.phone,
    this.email,
    this.name = "Student",
    this.curriculum = "somaliland",
    this.state,
    this.grade = 12,
    this.age,
    this.acceptedTerms = false,
    this.language = "en",
    this.isLoggedIn = true,
    this.textbooksOnly = false,
    this.activeSubject = "All Subjects",
    this.brightnessOverride,
    this.dailyQueriesUsed = 17,
    this.dailyQueriesLimit = 25,
    this.hapticsEnabled = true,
    this.notificationsEnabled = true,
    this.examCountdownEnabled = true,
    this.newBooksAlertEnabled = true,
    this.appLockEnabled = false,
    this.appLockTimeoutSeconds = 0,
    this.appLockPin,
    this.improveModelData = true,
    this.cachedMb = 0.0,
    this.downloadedBookIds = const [],
    this.threads = const [],
    this.activeThreadId = '',
  });

  String get gradeLabel => grade <= 8 ? 'Grade $grade' : 'Form ${grade - 8}';

  double get usagePercent => dailyQueriesLimit <= 0
      ? 0.0
      : (dailyQueriesUsed / dailyQueriesLimit).clamp(0.0, 1.0);

  StudentState copyWith({
    String? phone,
    String? email,
    String? name,
    String? curriculum,
    String? state,
    int? grade,
    int? age,
    bool? acceptedTerms,
    String? language,
    bool? isLoggedIn,
    bool? textbooksOnly,
    String? activeSubject,
    Brightness? brightnessOverride,
    bool clearBrightnessOverride = false,
    int? dailyQueriesUsed,
    int? dailyQueriesLimit,
    bool? hapticsEnabled,
    bool? notificationsEnabled,
    bool? examCountdownEnabled,
    bool? newBooksAlertEnabled,
    bool? appLockEnabled,
    int? appLockTimeoutSeconds,
    String? appLockPin,
    bool clearAppLockPin = false,
    bool? improveModelData,
    double? cachedMb,
    List<String>? downloadedBookIds,
    List<ChatThreadSummary>? threads,
    String? activeThreadId,
  }) {
    return StudentState(
      phone: phone ?? this.phone,
      email: email ?? this.email,
      name: name ?? this.name,
      curriculum: curriculum ?? this.curriculum,
      state: state ?? this.state,
      grade: grade ?? this.grade,
      age: age ?? this.age,
      acceptedTerms: acceptedTerms ?? this.acceptedTerms,
      language: language ?? this.language,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      textbooksOnly: textbooksOnly ?? this.textbooksOnly,
      activeSubject: activeSubject ?? this.activeSubject,
      brightnessOverride: clearBrightnessOverride
          ? null
          : (brightnessOverride ?? this.brightnessOverride),
      dailyQueriesUsed: dailyQueriesUsed ?? this.dailyQueriesUsed,
      dailyQueriesLimit: dailyQueriesLimit ?? this.dailyQueriesLimit,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      examCountdownEnabled: examCountdownEnabled ?? this.examCountdownEnabled,
      newBooksAlertEnabled: newBooksAlertEnabled ?? this.newBooksAlertEnabled,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      appLockTimeoutSeconds:
          appLockTimeoutSeconds ?? this.appLockTimeoutSeconds,
      appLockPin: clearAppLockPin ? null : (appLockPin ?? this.appLockPin),
      improveModelData: improveModelData ?? this.improveModelData,
      cachedMb: cachedMb ?? this.cachedMb,
      downloadedBookIds: downloadedBookIds ?? this.downloadedBookIds,
      threads: threads ?? this.threads,
      activeThreadId: activeThreadId ?? this.activeThreadId,
    );
  }
}

class StudentNotifier extends StateNotifier<StudentState> {
  static const _prefsKey = 'aqoonle_student_state_v1';

  StudentNotifier([super.initialState = const StudentState()]);

  static Future<StudentState> loadPersistedState() async {
    try {
      final token = await AuthApiService.instance.getToken();
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) {
        if (token != null && token.isNotEmpty) {
          return const StudentState(isLoggedIn: true, acceptedTerms: true);
        }
        return const StudentState(isLoggedIn: false);
      }
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final hasToken = token != null && token.isNotEmpty;
      final loggedIn = hasToken || (map['isLoggedIn'] == true);
      final brightStr = map['brightnessOverride'] as String?;
      Brightness? brightness;
      if (brightStr == 'dark') brightness = Brightness.dark;
      if (brightStr == 'light') brightness = Brightness.light;
      return StudentState(
        phone: map['phone'] as String?,
        email: map['email'] as String?,
        name: (map['name'] as String?) ?? 'Student',
        curriculum: (map['curriculum'] as String?) ?? 'somaliland',
        state: map['state'] as String?,
        grade: (map['grade'] as int?) ?? 12,
        age: map['age'] as int?,
        acceptedTerms: map['acceptedTerms'] == true,
        language: (map['language'] as String?) ?? 'en',
        isLoggedIn: loggedIn,
        textbooksOnly: map['textbooksOnly'] == true,
        activeSubject: (map['activeSubject'] as String?) ?? 'All Subjects',
        brightnessOverride: brightness,
        hapticsEnabled: map['hapticsEnabled'] != false,
        notificationsEnabled: map['notificationsEnabled'] != false,
        examCountdownEnabled: map['examCountdownEnabled'] != false,
        newBooksAlertEnabled: map['newBooksAlertEnabled'] != false,
        appLockEnabled: map['appLockEnabled'] == true,
        appLockTimeoutSeconds: (map['appLockTimeoutSeconds'] as int?) ?? 0,
        appLockPin: map['appLockPin'] as String?,
        improveModelData: map['improveModelData'] != false,
        cachedMb: (map['cachedMb'] as num?)?.toDouble() ?? 0.0,
      );
    } catch (_) {
      return const StudentState(isLoggedIn: false);
    }
  }

  void _persist() {
    unawaited(_writeToPrefs(state));
  }

  static Future<void> _writeToPrefs(StudentState s) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = <String, dynamic>{
        'phone': s.phone,
        'email': s.email,
        'name': s.name,
        'curriculum': s.curriculum,
        'state': s.state,
        'grade': s.grade,
        'age': s.age,
        'acceptedTerms': s.acceptedTerms,
        'language': s.language,
        'isLoggedIn': s.isLoggedIn,
        'textbooksOnly': s.textbooksOnly,
        'activeSubject': s.activeSubject,
        'brightnessOverride': s.brightnessOverride == Brightness.dark
            ? 'dark'
            : (s.brightnessOverride == Brightness.light ? 'light' : null),
        'hapticsEnabled': s.hapticsEnabled,
        'notificationsEnabled': s.notificationsEnabled,
        'examCountdownEnabled': s.examCountdownEnabled,
        'newBooksAlertEnabled': s.newBooksAlertEnabled,
        'appLockEnabled': s.appLockEnabled,
        'appLockTimeoutSeconds': s.appLockTimeoutSeconds,
        'appLockPin': s.appLockPin,
        'improveModelData': s.improveModelData,
        'cachedMb': s.cachedMb,
      };
      await prefs.setString(_prefsKey, jsonEncode(payload));
    } catch (_) {}
  }

  void completeAuth({
    String? name,
    String? phone,
    String? email,
    bool? acceptedTerms,
  }) {
    state = state.copyWith(
      name: (name != null && name.trim().isNotEmpty) ? name.trim() : state.name,
      phone: phone ?? state.phone,
      email: email ?? state.email,
      acceptedTerms: acceptedTerms ?? state.acceptedTerms,
      isLoggedIn: true,
    );
    _persist();
  }

  void completeAgeAndTerms({
    required int age,
    required bool acceptedTerms,
  }) {
    state = state.copyWith(
      age: age,
      acceptedTerms: acceptedTerms,
    );
    _persist();
  }

  void setName(String name) {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) {
      state = state.copyWith(name: trimmed);
      _persist();
    }
  }

  void setCurriculum(String curriculum, {String? federalState}) {
    state = state.copyWith(curriculum: curriculum, state: federalState);
    _persist();
  }

  void setGrade(int grade) {
    state = state.copyWith(grade: grade);
    _persist();
  }

  void setLanguage(String language) {
    state = state.copyWith(language: language);
    _persist();
  }

  void toggleTextbooksOnly(bool value) {
    state = state.copyWith(textbooksOnly: value);
    _persist();
  }

  void setActiveSubject(String subject) {
    state = state.copyWith(activeSubject: subject);
    _persist();
  }

  void setDarkMode(bool isDark) {
    state = state.copyWith(
      brightnessOverride: isDark ? Brightness.dark : Brightness.light,
    );
    _persist();
  }

  void setSystemTheme() {
    state = state.copyWith(clearBrightnessOverride: true);
    _persist();
  }

  void setHapticsEnabled(bool value) {
    state = state.copyWith(hapticsEnabled: value);
    _persist();
  }

  void setNotificationsEnabled(bool value) {
    state = state.copyWith(notificationsEnabled: value);
    _persist();
  }

  void setExamCountdownEnabled(bool value) {
    state = state.copyWith(examCountdownEnabled: value);
    _persist();
  }

  void setNewBooksAlertEnabled(bool value) {
    state = state.copyWith(newBooksAlertEnabled: value);
    _persist();
  }

  void setAppLockEnabled(bool value) {
    state = state.copyWith(appLockEnabled: value);
    _persist();
  }

  void setAppLockPin(String pin) {
    state = state.copyWith(appLockPin: pin, appLockEnabled: true);
    _persist();
  }

  void setAppLockTimeout(int seconds) {
    state = state.copyWith(appLockTimeoutSeconds: seconds);
    _persist();
  }

  void setImproveModelData(bool value) {
    state = state.copyWith(improveModelData: value);
    _persist();
  }

  void clearAppCache() {
    state = state.copyWith(cachedMb: 0.0, downloadedBookIds: const []);
    _persist();
  }

  void toggleBookDownload(String bookId) {
    final exists = state.downloadedBookIds.contains(bookId);
    final updated = exists
        ? state.downloadedBookIds.where((id) => id != bookId).toList()
        : [...state.downloadedBookIds, bookId];
    state = state.copyWith(
      downloadedBookIds: updated,
      cachedMb: updated.length * 14.2,
    );
  }

  void incrementUsage() {
    if (state.dailyQueriesUsed < state.dailyQueriesLimit) {
      state = state.copyWith(dailyQueriesUsed: state.dailyQueriesUsed + 1);
    }
  }

  void selectThread(String id) {
    state = state.copyWith(activeThreadId: id);
  }

  void setThreads(List<ChatThreadSummary> threads) {
    state = state.copyWith(threads: threads);
  }

  void upsertThread(ChatThreadSummary thread) {
    final remaining = state.threads.where((t) => t.id != thread.id).toList();
    state = state.copyWith(
      threads: [thread, ...remaining],
      activeThreadId: thread.id,
    );
  }

  void renameThread(String id, String newTitle) {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return;
    final updated = state.threads
        .map((t) => t.id == id ? t.copyWith(title: trimmed) : t)
        .toList();
    state = state.copyWith(threads: updated);
  }

  void deleteThread(String id) {
    final updated = state.threads.where((t) => t.id != id).toList();
    final nextActive = state.activeThreadId == id
        ? (updated.isNotEmpty ? updated.first.id : '')
        : state.activeThreadId;
    state = state.copyWith(threads: updated, activeThreadId: nextActive);
  }

  void clearAllThreads() {
    state = state.copyWith(threads: const [], activeThreadId: '');
  }

  void logout() {
    state = const StudentState(isLoggedIn: false);
    unawaited(AuthApiService.instance.clearToken());
    unawaited(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_prefsKey);
      } catch (_) {}
    }());
  }
}

final studentProvider =
    StateNotifierProvider<StudentNotifier, StudentState>((ref) {
  return StudentNotifier();
});
