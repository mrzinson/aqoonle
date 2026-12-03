import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  void logout() {
    state = const StudentState(isLoggedIn: false);
  }
}

final studentProvider =
    StateNotifierProvider<StudentNotifier, StudentState>((ref) {
  return StudentNotifier();
});
