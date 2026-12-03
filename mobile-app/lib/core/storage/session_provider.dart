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
  final String? name;
  final String curriculum; // "somaliland" or "somalia_federal"
  final String? state; // "puntland", "banaadir", etc.
  final int grade; // 1 - 12
  final bool isLoggedIn;
  final bool textbooksOnly; // Toggle: Textbooks only vs Web fallback
  final String activeSubject; // "Dhammaan" or specific subject
  final Brightness? brightnessOverride; // null = follow system
  final int dailyQueriesUsed;
  final int dailyQueriesLimit;
  final List<ChatThreadSummary> threads;
  final String activeThreadId;

  const StudentState({
    this.phone,
    this.name = "Arday",
    this.curriculum = "somaliland",
    this.state,
    this.grade = 12,
    this.isLoggedIn = true,
    this.textbooksOnly = true,
    this.activeSubject = "Dhammaan",
    this.brightnessOverride,
    this.dailyQueriesUsed = 17,
    this.dailyQueriesLimit = 25,
    this.threads = const [
      ChatThreadSummary(id: 't1', title: 'Sidee wadnuhu dhiigga u wareejiyaa?'),
      ChatThreadSummary(id: 't2', title: 'Formula-yada Newton ee Dhaqdhaqaaqa'),
      ChatThreadSummary(id: 't3', title: 'Imtixaanka Qaranka 2023 Biology G12'),
      ChatThreadSummary(id: 't4', title: 'Jawaabaha Buugga Kiimikada Bogga 88'),
      ChatThreadSummary(
          id: 't5', title: 'Xeerarka Tarbiyada & Aadaabta Islaamka'),
    ],
    this.activeThreadId = 't1',
  });

  double get usagePercent => dailyQueriesLimit <= 0
      ? 0.0
      : (dailyQueriesUsed / dailyQueriesLimit).clamp(0.0, 1.0);

  StudentState copyWith({
    String? phone,
    String? name,
    String? curriculum,
    String? state,
    int? grade,
    bool? isLoggedIn,
    bool? textbooksOnly,
    String? activeSubject,
    Brightness? brightnessOverride,
    bool clearBrightnessOverride = false,
    int? dailyQueriesUsed,
    int? dailyQueriesLimit,
    List<ChatThreadSummary>? threads,
    String? activeThreadId,
  }) {
    return StudentState(
      phone: phone ?? this.phone,
      name: name ?? this.name,
      curriculum: curriculum ?? this.curriculum,
      state: state ?? this.state,
      grade: grade ?? this.grade,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      textbooksOnly: textbooksOnly ?? this.textbooksOnly,
      activeSubject: activeSubject ?? this.activeSubject,
      brightnessOverride: clearBrightnessOverride
          ? null
          : (brightnessOverride ?? this.brightnessOverride),
      dailyQueriesUsed: dailyQueriesUsed ?? this.dailyQueriesUsed,
      dailyQueriesLimit: dailyQueriesLimit ?? this.dailyQueriesLimit,
      threads: threads ?? this.threads,
      activeThreadId: activeThreadId ?? this.activeThreadId,
    );
  }
}

class StudentNotifier extends StateNotifier<StudentState> {
  StudentNotifier() : super(const StudentState());

  void setCurriculum(String curriculum, {String? federalState}) {
    state = state.copyWith(curriculum: curriculum, state: federalState);
  }

  void setGrade(int grade) {
    state = state.copyWith(grade: grade);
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

  void logout() {
    state = const StudentState(isLoggedIn: false);
  }
}

final studentProvider =
    StateNotifierProvider<StudentNotifier, StudentState>((ref) {
  return StudentNotifier();
});
