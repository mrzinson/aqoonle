class AiExamQuestion {
  final int number;
  final String type; // mcq, true_false, short_answer
  final String question;
  final List<String> options;
  final String sourceLabel;

  const AiExamQuestion({
    required this.number,
    required this.type,
    required this.question,
    required this.options,
    required this.sourceLabel,
  });

  factory AiExamQuestion.fromJson(Map<String, dynamic> json) {
    return AiExamQuestion(
      number: (json['number'] as num?)?.toInt() ?? 1,
      type: (json['type'] as String?) ?? 'mcq',
      question: (json['question'] as String?) ?? '',
      options: ((json['options'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      sourceLabel: (json['source_label'] as String?) ?? 'Aqoonle AI',
    );
  }
}

class AiExamSession {
  final int id;
  final String subject;
  final String? topic;
  final String difficulty;
  final String questionFormat;
  final String sourceMode;
  final int durationMinutes;
  final int questionCount;
  final List<AiExamQuestion> questions;

  const AiExamSession({
    required this.id,
    required this.subject,
    this.topic,
    required this.difficulty,
    required this.questionFormat,
    required this.sourceMode,
    required this.durationMinutes,
    required this.questionCount,
    required this.questions,
  });

  factory AiExamSession.fromJson(Map<String, dynamic> json) {
    return AiExamSession(
      id: (json['id'] as num?)?.toInt() ?? 0,
      subject: (json['subject'] as String?) ?? '',
      topic: json['topic'] as String?,
      difficulty: (json['difficulty'] as String?) ?? 'medium',
      questionFormat: (json['question_format'] as String?) ?? 'mixed',
      sourceMode: (json['source_mode'] as String?) ?? 'ai',
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 10,
      questionCount: (json['question_count'] as num?)?.toInt() ?? 10,
      questions: ((json['questions'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AiExamQuestion.fromJson)
          .toList(),
    );
  }
}

class AiExamGradedItem {
  final int number;
  final String type;
  final String question;
  final List<String> options;
  final String studentAnswer;
  final String correctAnswer;
  final bool isCorrect;
  final double score;
  final double maxScore;
  final String greenPenCorrection;
  final String explanation;

  const AiExamGradedItem({
    required this.number,
    required this.type,
    required this.question,
    required this.options,
    required this.studentAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    required this.score,
    required this.maxScore,
    required this.greenPenCorrection,
    required this.explanation,
  });

  factory AiExamGradedItem.fromJson(Map<String, dynamic> json) {
    return AiExamGradedItem(
      number: (json['number'] as num?)?.toInt() ?? 1,
      type: (json['type'] as String?) ?? 'mcq',
      question: (json['question'] as String?) ?? '',
      options: ((json['options'] as List<dynamic>?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      studentAnswer: (json['student_answer'] as String?) ?? '',
      correctAnswer: (json['correct_answer'] as String?) ?? '',
      isCorrect: (json['is_correct'] as bool?) ?? false,
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      maxScore: (json['max_score'] as num?)?.toDouble() ?? 1.0,
      greenPenCorrection: (json['green_pen_correction'] as String?) ?? '',
      explanation: (json['explanation'] as String?) ?? '',
    );
  }
}

class AiExamResult {
  final int id;
  final String subject;
  final String? topic;
  final String difficulty;
  final String sourceMode;
  final double score;
  final double maxScore;
  final int percent;
  final String letterGrade;
  final String remark;
  final String status;
  final List<AiExamGradedItem> items;

  const AiExamResult({
    required this.id,
    required this.subject,
    this.topic,
    required this.difficulty,
    required this.sourceMode,
    required this.score,
    required this.maxScore,
    required this.percent,
    required this.letterGrade,
    required this.remark,
    required this.status,
    required this.items,
  });

  factory AiExamResult.fromJson(Map<String, dynamic> json) {
    return AiExamResult(
      id: (json['id'] as num?)?.toInt() ?? 0,
      subject: (json['subject'] as String?) ?? '',
      topic: json['topic'] as String?,
      difficulty: (json['difficulty'] as String?) ?? 'medium',
      sourceMode: (json['source_mode'] as String?) ?? 'ai',
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      maxScore: (json['max_score'] as num?)?.toDouble() ?? 0.0,
      percent: (json['percent'] as num?)?.toInt() ?? 0,
      letterGrade: (json['letter_grade'] as String?) ?? 'F',
      remark: (json['remark'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'graded',
      items: ((json['items'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AiExamGradedItem.fromJson)
          .toList(),
    );
  }
}

class AiExamHistoryItem {
  final int id;
  final String subject;
  final String? topic;
  final String difficulty;
  final int questionCount;
  final int percent;
  final String? letterGrade;
  final String status;

  const AiExamHistoryItem({
    required this.id,
    required this.subject,
    this.topic,
    required this.difficulty,
    required this.questionCount,
    required this.percent,
    this.letterGrade,
    required this.status,
  });

  factory AiExamHistoryItem.fromJson(Map<String, dynamic> json) {
    return AiExamHistoryItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      subject: (json['subject'] as String?) ?? '',
      topic: json['topic'] as String?,
      difficulty: (json['difficulty'] as String?) ?? 'medium',
      questionCount: (json['question_count'] as num?)?.toInt() ?? 0,
      percent: (json['percent'] as num?)?.toInt() ?? 0,
      letterGrade: json['letter_grade'] as String?,
      status: (json['status'] as String?) ?? 'graded',
    );
  }
}
