import 'package:flutter/foundation.dart';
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

  const StudentState({
    this.phone,
    this.name = "Arday",
    this.curriculum = "somaliland",
    this.state,
    this.grade = 12,
    this.isLoggedIn = true, // Default true for preview
    this.textbooksOnly = true,
    this.activeSubject = "Dhammaan",
  });

  StudentState copyWith({
    String? phone,
    String? name,
    String? curriculum,
    String? state,
    int? grade,
    bool? isLoggedIn,
    bool? textbooksOnly,
    String? activeSubject,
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
    );
  }
}

class StudentNotifier extends StateNotifier<StudentState> {
  StudentNotifier() : super(const StudentState());

  void setCurriculum(String curriculum, {String? state}) {
    state = this.state.copyWith(curriculum: curriculum, state: state);
  }

  void setGrade(int grade) {
    state = this.state.copyWith(grade: grade);
  }

  void toggleTextbooksOnly(bool value) {
    state = this.state.copyWith(textbooksOnly: value);
  }

  void setActiveSubject(String subject) {
    state = this.state.copyWith(activeSubject: subject);
  }

  void logout() {
    state = const StudentState(isLoggedIn: false);
  }
}

final studentProvider = StateNotifierProvider<StudentNotifier, StudentState>((ref) {
  return StudentNotifier();
});
