import 'package:dio/dio.dart';

import '../../../../core/network/auth_api_service.dart';
import '../domain/ai_exam_models.dart';

class AiExamEntitlementFailure extends ApiFailure {
  final String code;
  const AiExamEntitlementFailure(this.code, super.message);
}

class AiExamApiService {
  AiExamApiService._();
  static final AiExamApiService instance = AiExamApiService._();

  Dio _buildDio(String? token) => Dio(
        BaseOptions(
          baseUrl: AuthApiService.baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 75),
          headers: {
            'Content-Type': 'application/json',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
        ),
      );

  Future<List<AiExamHistoryItem>> fetchHistory() async {
    if (!AuthApiService.isConfigured) return const [];
    final token = await AuthApiService.instance.getToken();
    if (token == null || token.isEmpty) return const [];
    final dio = _buildDio(token);
    try {
      final res = await dio.get<List<dynamic>>('/v1/ai-exams/history');
      return (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AiExamHistoryItem.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<AiExamSession> generateExam({
    required String subject,
    String? topic,
    required String difficulty,
    required String questionFormat,
    required int questionCount,
    required int durationMinutes,
    required String language,
  }) async {
    final token = await AuthApiService.instance.getToken();
    if (token == null || token.isEmpty) {
      throw const ApiFailure('Fadlan marka hore gal akoonkaaga.');
    }
    final dio = _buildDio(token);
    try {
      final res = await dio.post<Map<String, dynamic>>(
        '/v1/ai-exams/generate',
        data: {
          'subject': subject,
          if (topic != null && topic.trim().isNotEmpty) 'topic': topic.trim(),
          'difficulty': difficulty,
          'question_format': questionFormat,
          'question_count': questionCount,
          'duration_minutes': durationMinutes,
          'language': language,
        },
      );
      return AiExamSession.fromJson(res.data ?? const {});
    } on DioException catch (e) {
      final detail = e.response?.data is Map<String, dynamic>
          ? e.response!.data['detail']
          : null;
      if (detail is Map<String, dynamic>) {
        throw AiExamEntitlementFailure(
          (detail['code'] as String?) ?? 'exam_locked',
          (detail['message'] as String?) ?? 'Fadlan qorshe dooro.',
        );
      }
      if (detail is String && detail.isNotEmpty) {
        throw ApiFailure(detail);
      }
      throw const ApiFailure('Imtixaanka lama samayn karin. Dib iskugu day.');
    }
  }

  Future<AiExamResult> submitExam({
    required int examId,
    required Map<String, String> answers,
    required int timeSpentSeconds,
  }) async {
    final token = await AuthApiService.instance.getToken();
    final dio = _buildDio(token);
    try {
      final res = await dio.post<Map<String, dynamic>>(
        '/v1/ai-exams/$examId/submit',
        data: {
          'answers': answers,
          'time_spent_seconds': timeSpentSeconds,
        },
      );
      return AiExamResult.fromJson(res.data ?? const {});
    } on DioException catch (e) {
      final detail = e.response?.data is Map<String, dynamic>
          ? (e.response!.data['detail']?.toString())
          : null;
      throw ApiFailure(detail ?? 'Saxidda imtixaanka cillad ayaa ku timid.');
    }
  }

  Future<void> cancelExam(int examId) async {
    final token = await AuthApiService.instance.getToken();
    if (token == null || token.isEmpty) return;
    final dio = _buildDio(token);
    try {
      await dio.post<void>('/v1/ai-exams/$examId/cancel');
    } catch (_) {}
  }
}
