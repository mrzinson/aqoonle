import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/auth_api_service.dart';

class NoInternetFailure extends ApiFailure {
  const NoInternetFailure(super.message);
}

Stream<List<int>> postSseStream({
  required String url,
  required Map<String, dynamic> body,
  String? token,
}) async* {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 180),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'text/event-stream',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
    ),
  );

  final Response<ResponseBody> response;
  try {
    response = await dio.post<ResponseBody>(
      url,
      data: body,
      options: Options(responseType: ResponseType.stream),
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
  try {
    await for (final Uint8List chunk in stream) {
      yield chunk;
    }
  } on DioException catch (e) {
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      throw const NoInternetFailure('No internet connection.');
    }
    throw ApiFailure('Connection interrupted (${e.message ?? 'network'}).');
  }
}
