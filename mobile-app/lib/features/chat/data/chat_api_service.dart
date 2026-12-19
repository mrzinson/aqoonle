import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/auth_api_service.dart';
import '../../../../core/storage/session_provider.dart';
import '../domain/chat_message.dart';
import 'sse_stream.dart';

export 'sse_stream.dart' show NoInternetFailure;

class ChatStreamEvent {
  final String type; // 'status', 'delta', 'done', 'error'
  final String? text;
  final String? phase;
  final int? threadId;
  final String? title;
  final List<BookSource> sources;
  final String? errorCode;
  final int retryAfterSeconds;

  const ChatStreamEvent({
    required this.type,
    this.text,
    this.phase,
    this.threadId,
    this.title,
    this.sources = const [],
    this.errorCode,
    this.retryAfterSeconds = 0,
  });
}

class ChatMessagePage {
  final List<ChatMessageModel> messages;
  final bool hasMore;
  final int? oldestBackendId;

  const ChatMessagePage({
    required this.messages,
    required this.hasMore,
    this.oldestBackendId,
  });
}

class ChatApiService {
  ChatApiService._();
  static final ChatApiService instance = ChatApiService._();

  final Map<int, ChatMessagePage> _threadCache = {};

  static List<BookSource> _parseSources(dynamic raw) {
    if (raw is! List) return const [];
    final out = <BookSource>[];
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        final title = (item['book_title'] as String?) ??
            (item['title'] as String?) ??
            'Book';
        final page = (item['page_number'] as num?)?.toInt() ?? 1;
        final bookId = (item['book_id'] as num?)?.toInt();
        out.add(
          BookSource(
            bookTitle: title,
            pageNumber: page,
            bookId: bookId,
          ),
        );
      }
    }
    return out;
  }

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
    String mode = 'chat',
  }) async* {
    final token = await AuthApiService.instance.getToken();

    final historyPayload = history
        .where((m) => m.content.trim().isNotEmpty)
        .take(12)
        .map((m) => {'role': m.role, 'content': m.content})
        .toList();

    final imagesB64 = images.take(5).map((b) => base64Encode(b)).toList();

    final stream = postSseStream(
      url: '${AuthApiService.baseUrl}/v1/chat/stream',
      token: token,
      body: {
        'message': message,
        if (threadId != null) 'thread_id': threadId,
        'curriculum': curriculum,
        'grade': grade,
        'subject': subject,
        'textbooks_only': textbooksOnly,
        'history': historyPayload,
        'images_base64': imagesB64,
        'mode': mode,
      },
    );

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
                title: parsed['title'] as String?,
                sources: _parseSources(parsed['sources']),
              );
            } else if (currentEvent == 'error') {
              yield ChatStreamEvent(
                type: 'error',
                text: parsed['message'] as String?,
                errorCode: parsed['code'] as String?,
                retryAfterSeconds:
                    (parsed['retry_after_seconds'] as num?)?.toInt() ?? 0,
              );
            }
          } catch (_) {
            // Ignore malformed SSE chunks
          }
        }
      }
    }
  }

  Future<List<ChatThreadSummary>> listThreads() async {
    final token = await AuthApiService.instance.getToken();
    if (token == null || token.isEmpty) return const [];
    final dio = _buildDio(token);
    try {
      final res = await dio.get<List<dynamic>>('/v1/chat/threads');
      final list = res.data ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => ChatThreadSummary(
              id: '${e['id']}',
              title: (e['title'] as String?) ?? 'New Chat',
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  bool hasCachedThread(int threadId) => _threadCache.containsKey(threadId);

  ChatMessagePage? getCachedThread(int threadId) => _threadCache[threadId];

  void cacheThreadMessages(
    int threadId,
    List<ChatMessageModel> messages, {
    required bool hasMore,
    int? oldestBackendId,
  }) {
    _threadCache[threadId] = ChatMessagePage(
      messages: List<ChatMessageModel>.unmodifiable(messages),
      hasMore: hasMore,
      oldestBackendId: oldestBackendId,
    );
  }

  void invalidateThreadCache(int threadId) => _threadCache.remove(threadId);

  void clearCache() => _threadCache.clear();

  Future<ChatMessagePage> loadThreadMessagesPage(
    int threadId, {
    int limit = 3,
    int? beforeId,
    bool useCache = true,
  }) async {
    if (beforeId == null && useCache && _threadCache.containsKey(threadId)) {
      return _threadCache[threadId]!;
    }
    final token = await AuthApiService.instance.getToken();
    if (token == null || token.isEmpty) {
      return const ChatMessagePage(messages: [], hasMore: false);
    }
    final dio = _buildDio(token);
    try {
      final res = await dio.get<Map<String, dynamic>>(
        '/v1/chat/threads/$threadId/messages',
        queryParameters: {
          'limit': limit,
          if (beforeId != null) 'before_id': beforeId,
        },
      );
      final data = res.data ?? const <String, dynamic>{};
      final rawList = (data['messages'] as List<dynamic>?) ?? const [];
      final hasMore = (data['has_more'] as bool?) ?? false;

      int? oldestId;
      final parsed = <ChatMessageModel>[];
      for (final item in rawList) {
        if (item is! Map<String, dynamic>) continue;
        final msgId = item['id'] as int?;
        if (msgId != null && (oldestId == null || msgId < oldestId)) {
          oldestId = msgId;
        }
        final rawAttachments =
            (item['attachments'] as List<dynamic>?) ?? const [];
        final decodedImages = <Uint8List>[];
        for (final att in rawAttachments) {
          if (att is String && att.isNotEmpty) {
            try {
              decodedImages.add(base64Decode(att));
            } catch (_) {}
          }
        }
        parsed.add(
          ChatMessageModel(
            id: 'db_${item['id']}',
            role: (item['role'] as String?) ?? 'assistant',
            content: (item['content'] as String?) ?? '',
            images: decodedImages,
            sources: _parseSources(item['sources']),
            isInternetFallback:
                (item['is_internet_fallback'] as bool?) ?? false,
            createdAt:
                DateTime.tryParse((item['created_at'] as String?) ?? '') ??
                    DateTime.now(),
          ),
        );
      }

      if (beforeId == null) {
        final page = ChatMessagePage(
          messages: parsed,
          hasMore: hasMore,
          oldestBackendId: oldestId,
        );
        _threadCache[threadId] = page;
        return page;
      } else {
        final existing = _threadCache[threadId];
        if (existing != null) {
          final merged = [...parsed, ...existing.messages];
          _threadCache[threadId] = ChatMessagePage(
            messages: merged,
            hasMore: hasMore,
            oldestBackendId: oldestId ?? existing.oldestBackendId,
          );
        }
        return ChatMessagePage(
          messages: parsed,
          hasMore: hasMore,
          oldestBackendId: oldestId,
        );
      }
    } catch (_) {
      return const ChatMessagePage(messages: [], hasMore: false);
    }
  }

  Future<void> renameThread(int threadId, String title) async {
    final token = await AuthApiService.instance.getToken();
    if (token == null || token.isEmpty) return;
    final dio = _buildDio(token);
    try {
      await dio.patch<void>(
        '/v1/chat/threads/$threadId',
        data: {'title': title},
      );
    } catch (_) {}
  }

  Future<void> deleteThread(int threadId) async {
    _threadCache.remove(threadId);
    final token = await AuthApiService.instance.getToken();
    if (token == null || token.isEmpty) return;
    final dio = _buildDio(token);
    try {
      await dio.delete<void>('/v1/chat/threads/$threadId');
    } catch (_) {}
  }

  Future<void> clearAllThreads() async {
    _threadCache.clear();
    final token = await AuthApiService.instance.getToken();
    if (token == null || token.isEmpty) return;
    final dio = _buildDio(token);
    try {
      await dio.delete<void>('/v1/chat/threads');
    } catch (_) {}
  }
}
