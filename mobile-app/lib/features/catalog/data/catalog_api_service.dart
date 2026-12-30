import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/network/auth_api_service.dart';

class CatalogBook {
  final int id;
  final String title;
  final String curriculum;
  final int grade;
  final String gradeLabel;
  final String subject;
  final String language;
  final bool hasCover;
  final bool hasPdf;
  final int pageCount;

  const CatalogBook({
    required this.id,
    required this.title,
    required this.curriculum,
    required this.grade,
    required this.gradeLabel,
    required this.subject,
    required this.language,
    required this.hasCover,
    required this.hasPdf,
    required this.pageCount,
  });

  factory CatalogBook.fromJson(Map<String, dynamic> json) {
    return CatalogBook(
      id: (json['id'] as num).toInt(),
      title: (json['title'] as String?) ?? '',
      curriculum: (json['curriculum'] as String?) ?? 'somaliland',
      grade: (json['grade'] as num?)?.toInt() ?? 12,
      gradeLabel: (json['grade_label'] as String?) ?? 'Form 4',
      subject: (json['subject'] as String?) ?? 'General',
      language: (json['language'] as String?) ?? 'en',
      hasCover: json['has_cover'] == true,
      hasPdf: json['has_pdf'] == true,
      pageCount: (json['page_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class CatalogExam {
  final int id;
  final String title;
  final String curriculum;
  final int year;
  final int grade;
  final String gradeLabel;
  final String subject;
  final bool hasCover;
  final bool hasPdf;
  final int durationMinutes;

  const CatalogExam({
    required this.id,
    required this.title,
    required this.curriculum,
    required this.year,
    required this.grade,
    required this.gradeLabel,
    required this.subject,
    required this.hasCover,
    required this.hasPdf,
    required this.durationMinutes,
  });

  factory CatalogExam.fromJson(Map<String, dynamic> json) {
    return CatalogExam(
      id: (json['id'] as num).toInt(),
      title: (json['title'] as String?) ?? '',
      curriculum: (json['curriculum'] as String?) ?? 'somaliland',
      year: (json['year'] as num?)?.toInt() ?? 2024,
      grade: (json['grade'] as num?)?.toInt() ?? 12,
      gradeLabel: (json['grade_label'] as String?) ?? 'Form 4',
      subject: (json['subject'] as String?) ?? 'General',
      hasCover: json['has_cover'] == true,
      hasPdf: json['has_pdf'] == true,
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 90,
    );
  }
}

class CatalogApiService {
  CatalogApiService._();
  static final CatalogApiService instance = CatalogApiService._();

  final Map<String, List<CatalogBook>> _booksCache = {};
  final Map<String, List<CatalogExam>> _examsCache = {};

  Dio get _dio => Dio(
        BaseOptions(
          baseUrl: AuthApiService.baseUrl,
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 45),
        ),
      );

  String bookCoverUrl(int id) => '${AuthApiService.baseUrl}/v1/books/$id/cover';
  String bookPdfUrl(int id) => '${AuthApiService.baseUrl}/v1/books/$id/pdf';
  String examCoverUrl(int id) => '${AuthApiService.baseUrl}/v1/exams/$id/cover';
  String examPdfUrl(int id) => '${AuthApiService.baseUrl}/v1/exams/$id/pdf';

  String? pageImageUrl(String cacheKey, int pageNumber) {
    if (!AuthApiService.isConfigured) return null;
    if (cacheKey.startsWith('book_')) {
      final id = int.tryParse(cacheKey.substring(5));
      if (id != null) {
        return '${AuthApiService.baseUrl}/v1/books/$id/pages/$pageNumber/image';
      }
    } else if (cacheKey.startsWith('exam_')) {
      final id = int.tryParse(cacheKey.substring(5));
      if (id != null) {
        return '${AuthApiService.baseUrl}/v1/exams/$id/pages/$pageNumber/image';
      }
    }
    return null;
  }

  Future<({String mode, int totalPages})> fetchPagesManifest(
      String cacheKey) async {
    if (!AuthApiService.isConfigured) {
      return (mode: 'pdf', totalPages: 0);
    }
    String? path;
    if (cacheKey.startsWith('book_')) {
      final id = int.tryParse(cacheKey.substring(5));
      if (id != null) path = '/v1/books/$id/pages-manifest';
    } else if (cacheKey.startsWith('exam_')) {
      final id = int.tryParse(cacheKey.substring(5));
      if (id != null) path = '/v1/exams/$id/pages-manifest';
    }
    if (path == null) return (mode: 'pdf', totalPages: 0);

    try {
      final res = await _dio.get<Map<String, dynamic>>(path);
      final data = res.data;
      if (data != null) {
        final mode = (data['mode'] as String?) ?? 'pdf';
        final total = (data['total_pages'] as num?)?.toInt() ?? 0;
        return (mode: mode, totalPages: total);
      }
    } catch (_) {}
    return (mode: 'pdf', totalPages: 0);
  }

  Future<List<CatalogBook>> fetchBooks({
    String? curriculum,
    int? grade,
    String? subject,
    String? query,
  }) async {
    if (!AuthApiService.isConfigured) return const [];
    final cacheKey =
        '${curriculum ?? ''}|${grade ?? ''}|${subject ?? ''}|${query?.trim() ?? ''}';
    Object? lastError;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final res = await _dio.get<List<dynamic>>(
          '/v1/books',
          queryParameters: {
            if (curriculum != null && curriculum.isNotEmpty)
              'curriculum': curriculum,
            if (grade != null) 'grade': grade,
            if (subject != null && subject.isNotEmpty && subject != 'All')
              'subject': subject,
            if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          },
        );
        final raw = res.data ?? const [];
        final list = raw
            .whereType<Map<String, dynamic>>()
            .map(CatalogBook.fromJson)
            .toList();
        _booksCache[cacheKey] = list;
        return list;
      } catch (e) {
        lastError = e;
        if (attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }
    }
    final cached = _booksCache[cacheKey];
    if (cached != null && cached.isNotEmpty) return cached;
    throw lastError!;
  }

  Future<List<CatalogExam>> fetchExams({
    String? curriculum,
    int? year,
    int? grade,
    String? subject,
  }) async {
    if (!AuthApiService.isConfigured) return const [];
    final cacheKey =
        '${curriculum ?? ''}|${year ?? ''}|${grade ?? ''}|${subject ?? ''}';
    Object? lastError;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final res = await _dio.get<List<dynamic>>(
          '/v1/exams',
          queryParameters: {
            if (curriculum != null && curriculum.isNotEmpty)
              'curriculum': curriculum,
            if (year != null) 'year': year,
            if (grade != null) 'grade': grade,
            if (subject != null && subject.isNotEmpty && subject != 'All')
              'subject': subject,
          },
        );
        final raw = res.data ?? const [];
        final list = raw
            .whereType<Map<String, dynamic>>()
            .map(CatalogExam.fromJson)
            .toList();
        _examsCache[cacheKey] = list;
        return list;
      } catch (e) {
        lastError = e;
        if (attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }
    }
    final cached = _examsCache[cacheKey];
    if (cached != null && cached.isNotEmpty) return cached;
    throw lastError!;
  }

  Future<String?> getLocalPdfPath(String cacheKey) async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/aqoonle_pdfs/$cacheKey.pdf');
      if (await file.exists() && await file.length() > 100) {
        return file.path;
      }
    } catch (_) {}
    return null;
  }

  Future<String?> downloadPdfToCache({
    required String url,
    required String cacheKey,
    void Function(double progress)? onProgress,
  }) async {
    if (kIsWeb) return null;
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/aqoonle_pdfs');
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    final targetPath = '${folder.path}/$cacheKey.pdf';
    final tmpPath = '$targetPath.tmp';
    final tmpFile = File(tmpPath);
    if (await tmpFile.exists()) {
      await tmpFile.delete();
    }
    await _dio.download(
      url,
      tmpPath,
      options: Options(receiveTimeout: const Duration(minutes: 5)),
      onReceiveProgress: (received, total) {
        if (onProgress != null && total > 0) {
          onProgress((received / total).clamp(0.0, 1.0));
        }
      },
    );
    final downloaded = File(tmpPath);
    if (!await downloaded.exists() || await downloaded.length() < 100) {
      throw Exception('Downloaded file is empty.');
    }
    final targetFile = File(targetPath);
    if (await targetFile.exists()) {
      await targetFile.delete();
    }
    await downloaded.rename(targetPath);
    return targetPath;
  }

  Future<Set<String>> listCachedKeys() async {
    if (kIsWeb) return const {};
    try {
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/aqoonle_pdfs');
      if (!await folder.exists()) return const {};
      final keys = <String>{};
      await for (final entity in folder.list()) {
        if (entity is File && entity.path.endsWith('.pdf')) {
          final name = entity.uri.pathSegments.last;
          if (name.endsWith('.pdf') && await entity.length() > 100) {
            keys.add(name.substring(0, name.length - 4));
          }
        }
      }
      return keys;
    } catch (_) {
      return const {};
    }
  }

  Future<void> removeCachedPdf(String cacheKey) async {
    if (kIsWeb) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/aqoonle_pdfs/$cacheKey.pdf');
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  Future<({double booksMb, double examsMb})> getCacheBreakdown() async {
    if (kIsWeb) return (booksMb: 0.0, examsMb: 0.0);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/aqoonle_pdfs');
      if (!await folder.exists()) return (booksMb: 0.0, examsMb: 0.0);
      var booksBytes = 0;
      var examsBytes = 0;
      await for (final entity in folder.list()) {
        if (entity is File && entity.path.endsWith('.pdf')) {
          final len = await entity.length();
          final name = entity.uri.pathSegments.last;
          if (name.startsWith('exam_')) {
            examsBytes += len;
          } else {
            booksBytes += len;
          }
        }
      }
      return (
        booksMb: booksBytes / (1024 * 1024),
        examsMb: examsBytes / (1024 * 1024),
      );
    } catch (_) {
      return (booksMb: 0.0, examsMb: 0.0);
    }
  }

  Future<void> clearAllCachedPdfs() async {
    if (kIsWeb) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/aqoonle_pdfs');
      if (await folder.exists()) {
        await folder.delete(recursive: true);
      }
    } catch (_) {}
  }
}
