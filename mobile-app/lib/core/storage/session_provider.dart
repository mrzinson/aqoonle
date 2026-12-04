import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  final bool appLockEnabled;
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
    this.appLockEnabled = false,
    this.improveModelData = true,
    this.cachedMb = 42.5,
    this.downloadedBookIds = const ['b_f4_bio', 'b_f4_chem'],
    this.threads = const [
      ChatThreadSummary(id: 't1', title: 'Sidee wadnuhu dhiigga u wareejiyaa?'),
      ChatThreadSummary(id: 't2', title: 'Newton\'s Laws of Motion'),
      ChatThreadSummary(id: 't3', title: 'National Exam 2023 Biology G12'),
      ChatThreadSummary(id: 't4', title: 'Chemistry Textbook Page 88'),
      ChatThreadSummary(id: 't5', title: 'Xeerarka Tarbiyada & Aadaabta'),
    ],
    this.activeThreadId = 't1',
  });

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
    bool? appLockEnabled,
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
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      improveModelData: improveModelData ?? this.improveModelData,
      cachedMb: cachedMb ?? this.cachedMb,
      downloadedBookIds: downloadedBookIds ?? this.downloadedBookIds,
      threads: threads ?? this.threads,
      activeThreadId: activeThreadId ?? this.activeThreadId,
    );
  }
}

class StudentNotifier extends StateNotifier<StudentState> {
  StudentNotifier() : super(const StudentState());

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
  }

  void completeAgeAndTerms({
    required int age,
    required bool acceptedTerms,
  }) {
    state = state.copyWith(
      age: age,
      acceptedTerms: acceptedTerms,
    );
  }

  void setName(String name) {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) {
      state = state.copyWith(name: trimmed);
    }
  }

  void setCurriculum(String curriculum, {String? federalState}) {
    state = state.copyWith(curriculum: curriculum, state: federalState);
  }

  void setGrade(int grade) {
    state = state.copyWith(grade: grade);
  }

  void setLanguage(String language) {
    state = state.copyWith(language: language);
  }

  void toggleTextbooksOnly(bool value) {
    state = state.copyWith(textbooksOnly: value);
  }

  void setActiveSubject(String subject) {
    state = state.copyWith(activeSubject: subject);
  }

  void setDarkMode(bool isDark) {
    state = state.copyWith(
      brightnessOverride: isDark ? Brightness.dark : Brightness.light,
    );
  }

  void setSystemTheme() {
    state = state.copyWith(clearBrightnessOverride: true);
  }

  void setHapticsEnabled(bool value) {
    state = state.copyWith(hapticsEnabled: value);
  }

  void setNotificationsEnabled(bool value) {
    state = state.copyWith(notificationsEnabled: value);
  }

  void setAppLockEnabled(bool value) {
    state = state.copyWith(appLockEnabled: value);
  }

  void setImproveModelData(bool value) {
    state = state.copyWith(improveModelData: value);
  }

  void clearAppCache() {
    state = state.copyWith(cachedMb: 0.0, downloadedBookIds: const []);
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
  }
}

final studentProvider =
    StateNotifierProvider<StudentNotifier, StudentState>((ref) {
  return StudentNotifier();
});
