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
  final List<BookSource> sources;
  final bool isInternetFallback;
  final DateTime createdAt;

  const ChatMessageModel({
    required this.id,
    required this.role,
    required this.content,
    this.sources = const [],
    this.isInternetFallback = false,
    required this.createdAt,
  });

  bool get isUser => role == 'user';
}
