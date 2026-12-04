import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/auth_api_service.dart';
import '../domain/chat_message.dart';

class NoInternetFailure extends ApiFailure {
  const NoInternetFailure(super.message);
}

class ChatStreamEvent {
  final String type; // 'status', 'delta', 'done', 'error'
  final String? text;
  final String? phase;
  final int? threadId;

  const ChatStreamEvent({
    required this.type,
    this.text,
    this.phase,
    this.threadId,
  });
}

class ChatApiService {
  ChatApiService._();
  static final ChatApiService instance = ChatApiService._();

  Dio _buildDio(String? token) => Dio(
        BaseOptions(
          baseUrl: AuthApiService.baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 90),
          headers: {
            'Content-Type': 'application/json',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
        ),
      );

  Stream<ChatStreamEvent> streamChat({
    required String message,
    int? threadId,
    required String curriculum,
    required int grade,
    required String subject,
    required bool textbooksOnly,
    required List<ChatMessageModel> history,
    required List<Uint8List> images,
  }) async* {
    final token = await AuthApiService.instance.getToken();
    final dio = _buildDio(token);

    final historyPayload = history
        .where((m) => m.content.trim().isNotEmpty)
        .take(12)
        .map((m) => {'role': m.role, 'content': m.content})
        .toList();

    final imagesB64 = images.take(5).map((b) => base64Encode(b)).toList();

    final Response<ResponseBody> response;
    try {
      response = await dio.post<ResponseBody>(
        '/v1/chat/stream',
        data: {
          'message': message,
          if (threadId != null) 'thread_id': threadId,
          'curriculum': curriculum,
          'grade': grade,
          'subject': subject,
          'textbooks_only': textbooksOnly,
          'history': historyPayload,
          'images_base64': imagesB64,
        },
        options: Options(
          responseType: ResponseType.stream,
          headers: const {'Accept': 'text/event-stream'},
        ),
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw const NoInternetFailure('No internet connection.');
      }
      throw ApiFailure(
        'Server error (${e.response?.statusCode ?? 'unknown'}). Please try again.',
      );
    }

    final stream = response.data?.stream;
    if (stream == null) {
      throw const ApiFailure('Empty response stream.');
    }

    var buffer = '';
    var currentEvent = 'message';

    await for (final chunkBytes in stream) {
      buffer += utf8.decode(chunkBytes, allowMalformed: true);
      while (true) {
        final newlineIdx = buffer.indexOf('\n');
        if (newlineIdx == -1) break;
        final line = buffer.substring(0, newlineIdx).trimRight();
        buffer = buffer.substring(newlineIdx + 1);

        if (line.isEmpty) {
          currentEvent = 'message';
          continue;
        }
        if (line.startsWith('event:')) {
          currentEvent = line.substring(6).trim();
          continue;
        }
        if (line.startsWith('data:')) {
          final rawData = line.substring(5).trim();
          if (rawData.isEmpty) continue;
          try {
            final parsed = jsonDecode(rawData) as Map<String, dynamic>;
            if (currentEvent == 'status') {
              yield ChatStreamEvent(
                type: 'status',
                phase: parsed['phase'] as String?,
              );
            } else if (currentEvent == 'delta') {
              yield ChatStreamEvent(
                type: 'delta',
                text: parsed['text'] as String?,
              );
            } else if (currentEvent == 'done') {
              yield ChatStreamEvent(
                type: 'done',
                threadId: parsed['thread_id'] as int?,
              );
            } else if (currentEvent == 'error') {
              yield ChatStreamEvent(
                type: 'error',
                text: parsed['message'] as String?,
              );
            }
          } catch (_) {
            // Ignore malformed SSE chunks
          }
        }
      }
    }
  }
}
