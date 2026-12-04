import 'dart:typed_data';

enum MessageSendStatus { sent, sending, failedNoInternet, failedError }

class BookSource {
  final String bookTitle;
  final int pageNumber;
  final int? bookId;

  const BookSource({
    required this.bookTitle,
    required this.pageNumber,
    this.bookId,
  });
}

class ChatMessageModel {
  final String id;
  final String role; // "user" or "assistant"
  final String content;
  final List<Uint8List> images;
  final List<BookSource> sources;
  final bool isInternetFallback;
  final bool textbooksOnlyApplied;
  final MessageSendStatus sendStatus;
  final String? sendErrorText;
  final String? thinkingPhase; // 'reading_image', 'thinking', or null
  final DateTime createdAt;

  const ChatMessageModel({
    required this.id,
    required this.role,
    required this.content,
    this.images = const [],
    this.sources = const [],
    this.isInternetFallback = false,
    this.textbooksOnlyApplied = false,
    this.sendStatus = MessageSendStatus.sent,
    this.sendErrorText,
    this.thinkingPhase,
    required this.createdAt,
  });

  bool get isUser => role == 'user';

  ChatMessageModel copyWith({
    String? content,
    List<BookSource>? sources,
    bool? isInternetFallback,
    bool? textbooksOnlyApplied,
    MessageSendStatus? sendStatus,
    String? sendErrorText,
    bool clearSendErrorText = false,
    String? thinkingPhase,
    bool clearThinkingPhase = false,
  }) {
    return ChatMessageModel(
      id: id,
      role: role,
      content: content ?? this.content,
      images: images,
      sources: sources ?? this.sources,
      isInternetFallback: isInternetFallback ?? this.isInternetFallback,
      textbooksOnlyApplied: textbooksOnlyApplied ?? this.textbooksOnlyApplied,
      sendStatus: sendStatus ?? this.sendStatus,
      sendErrorText:
          clearSendErrorText ? null : (sendErrorText ?? this.sendErrorText),
      thinkingPhase:
          clearThinkingPhase ? null : (thinkingPhase ?? this.thinkingPhase),
      createdAt: createdAt,
    );
  }
}
