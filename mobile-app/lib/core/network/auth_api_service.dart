import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';

class ApiFailure implements Exception {
  final String message;
  const ApiFailure(this.message);

  @override
  String toString() => message;
}

class WhatsAppSessionData {
  final String code;
  final String sessionToken;
  final String whatsappUrl;

  const WhatsAppSessionData({
    required this.code,
    required this.sessionToken,
    required this.whatsappUrl,
  });
}

class AuthResultData {
  final String accessToken;
  final bool isNewUser;
  final String? name;
  final String? phone;
  final String? email;
  final bool acceptedTerms;

  const AuthResultData({
    required this.accessToken,
    required this.isNewUser,
    this.name,
    this.phone,
    this.email,
    required this.acceptedTerms,
  });

  factory AuthResultData.fromJson(Map<String, dynamic> json) {
    final user = (json['user'] as Map?)?.cast<String, dynamic>() ?? {};
    return AuthResultData(
      accessToken: json['access_token'] as String? ?? '',
      isNewUser: json['is_new_user'] as bool? ?? false,
      name: user['name'] as String?,
      phone: user['phone'] as String?,
      email: user['email'] as String?,
      acceptedTerms: user['accepted_terms'] as bool? ?? false,
    );
  }
}

class AuthApiService {
  AuthApiService._();
  static final AuthApiService instance = AuthApiService._();

  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );
  static const String _envGoogleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
    defaultValue: '',
  );

  String? _cachedGoogleClientId;
  bool _googleInitialized = false;

  static String get baseUrl {
    var defined = _envBaseUrl.trim();
    if (defined.isNotEmpty) {
      while (defined.endsWith('/')) {
        defined = defined.substring(0, defined.length - 1);
      }
      if (defined.endsWith('/v1')) {
        defined = defined.substring(0, defined.length - 3);
      }
      return defined;
    }
    if (kDebugMode && kIsWeb) {
      final rawHost = Uri.base.host;
      final host =
          (rawHost.isEmpty || rawHost == 'localhost') ? '127.0.0.1' : rawHost;
      return 'http://$host:8000';
    }
    return '';
  }

  static bool get isConfigured => baseUrl.isNotEmpty;

  static const _tokenKey = 'aqoonle_jwt_token';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Dio get _dio {
    final d = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 45),
        receiveTimeout: const Duration(seconds: 60),
        headers: const {'Content-Type': 'application/json'},
      ),
    );
    d.interceptors.add(
      InterceptorsWrapper(
        onError: (err, handler) async {
          final retried = err.requestOptions.extra['_retried'] == true;
          final status = err.response?.statusCode;
          final isTransient = err.type == DioExceptionType.connectionTimeout ||
              err.type == DioExceptionType.connectionError ||
              err.type == DioExceptionType.receiveTimeout ||
              (status != null &&
                  (status == 502 || status == 503 || status == 504));
          if (!retried && isTransient) {
            err.requestOptions.extra['_retried'] = true;
            await Future<void>.delayed(const Duration(milliseconds: 1200));
            try {
              final res = await d.fetch<dynamic>(err.requestOptions);
              return handler.resolve(res);
            } on DioException catch (retryErr) {
              return handler.next(retryErr);
            }
          }
          return handler.next(err);
        },
      ),
    );
    return d;
  }

  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<String?> getToken() => _storage.read(key: _tokenKey);

  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  String _extractError(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['detail'] is String) {
      return data['detail'] as String;
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return 'Could not reach the server. Check your internet connection.';
    }
    final status = e.response?.statusCode;
    if (status != null) {
      return 'Request failed (HTTP $status). Please try again.';
    }
    return 'Request failed. Please try again.';
  }

  Future<String> _resolveGoogleClientId() async {
    if (_envGoogleClientId.trim().isNotEmpty) {
      return _envGoogleClientId.trim();
    }
    if (_cachedGoogleClientId != null && _cachedGoogleClientId!.isNotEmpty) {
      return _cachedGoogleClientId!;
    }
    try {
      final res = await _dio.get<Map<String, dynamic>>('/v1/auth/config');
      final id = (res.data?['google_client_id'] as String?)?.trim() ?? '';
      if (id.isNotEmpty) {
        _cachedGoogleClientId = id;
        return id;
      }
    } catch (_) {}
    return '';
  }

  Future<AuthResultData?> signInWithGoogle() async {
    final serverClientId = await _resolveGoogleClientId();
    if (serverClientId.isEmpty) {
      throw const ApiFailure(
        'Google Sign-In is not configured yet on the server.',
      );
    }

    try {
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(
          serverClientId: serverClientId,
        );
        _googleInitialized = true;
      }
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email', 'profile'],
      );
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const ApiFailure(
          'Could not get Google ID token. Please try again.',
        );
      }
      final res = await _dio.post<Map<String, dynamic>>(
        '/v1/auth/google',
        data: {'id_token': idToken},
      );
      final auth = AuthResultData.fromJson(res.data!);
      await saveToken(auth.accessToken);
      return auth;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      final desc = (e.description ?? '').trim();
      final detail = desc.isNotEmpty ? ': $desc' : '';
      throw ApiFailure(
        'Google Sign-In failed (${e.code.name}$detail). Please try again.',
      );
    } on DioException catch (e) {
      throw ApiFailure(_extractError(e));
    }
  }

  Future<AuthResultData> signup({
    required String name,
    String? phone,
    String? email,
    required String password,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/v1/auth/signup',
        data: {
          'name': name,
          if (phone != null) 'phone': phone,
          if (email != null) 'email': email,
          'password': password,
        },
      );
      final auth = AuthResultData.fromJson(res.data!);
      await saveToken(auth.accessToken);
      return auth;
    } on DioException catch (e) {
      throw ApiFailure(_extractError(e));
    }
  }

  Future<AuthResultData> login({
    String? phone,
    String? email,
    required String password,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/v1/auth/login',
        data: {
          if (phone != null) 'phone': phone,
          if (email != null) 'email': email,
          'password': password,
        },
      );
      final auth = AuthResultData.fromJson(res.data!);
      await saveToken(auth.accessToken);
      return auth;
    } on DioException catch (e) {
      throw ApiFailure(_extractError(e));
    }
  }

  Future<WhatsAppSessionData> initiateWhatsApp([String? phone]) async {
    try {
      final clean = phone?.trim();
      final res = await _dio.post<Map<String, dynamic>>(
        '/v1/auth/whatsapp/initiate',
        data: (clean != null && clean.isNotEmpty) ? {'phone': clean} : const {},
      );
      final data = res.data!;
      return WhatsAppSessionData(
        code: data['code'] as String,
        sessionToken: data['session_token'] as String,
        whatsappUrl: data['whatsapp_url'] as String,
      );
    } on DioException catch (e) {
      throw ApiFailure(_extractError(e));
    }
  }

  Future<AuthResultData?> getMe() async {
    final token = await getToken();
    if (token == null || token.isEmpty || !isConfigured) return null;
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/v1/auth/me',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final userJson = res.data;
      if (userJson == null) return null;
      return AuthResultData.fromJson({
        'access_token': token,
        'user': userJson,
      });
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await clearToken();
        return null;
      }
      rethrow;
    }
  }

  Future<AuthResultData?> checkWhatsApp(String sessionToken) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/v1/auth/whatsapp/check',
        data: {'session_token': sessionToken},
      );
      final data = res.data!;
      if (data['verified'] == true && data['access_token'] is String) {
        final auth = AuthResultData.fromJson(data);
        await saveToken(auth.accessToken);
        return auth;
      }
      return null;
    } on DioException catch (e) {
      throw ApiFailure(_extractError(e));
    }
  }

  Future<void> completeOnboarding({
    required String curriculum,
    String? state,
    required int grade,
    required int age,
  }) async {
    final token = await getToken();
    if (token == null || token.isEmpty) return;

    try {
      await _dio.post<void>(
        '/v1/auth/onboarding',
        data: {
          'curriculum': curriculum,
          if (curriculum == 'somalia_federal' && state != null) 'state': state,
          'grade': grade,
          'age': age,
          'accepted_terms': true,
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
    } on DioException catch (e) {
      throw ApiFailure(_extractError(e));
    }
  }

  Future<void> deleteAccount() async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      throw const ApiFailure('Fadlan marka hore gal akoonkaaga.');
    }
    try {
      await _dio.delete<void>(
        '/v1/auth/me',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      await clearToken();
    } on DioException catch (e) {
      throw ApiFailure(_extractError(e));
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      throw const ApiFailure('Fadlan marka hore gal akoonkaaga.');
    }
    try {
      await _dio.post<void>(
        '/v1/auth/change-password',
        data: {
          'current_password': currentPassword,
          'new_password': newPassword,
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
    } on DioException catch (e) {
      throw ApiFailure(_extractError(e));
    }
  }

  Future<Map<String, dynamic>> exportStudyData() async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      throw const ApiFailure('Fadlan marka hore gal akoonkaaga.');
    }
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/v1/auth/me/export',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return res.data ?? const {};
    } on DioException catch (e) {
      throw ApiFailure(_extractError(e));
    }
  }

  Future<void> submitIssueReport(String message) async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      throw const ApiFailure('Fadlan marka hore gal akoonkaaga.');
    }
    try {
      await _dio.post<void>(
        '/v1/support/report',
        data: {'message': message.trim()},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
    } on DioException catch (e) {
      throw ApiFailure(_extractError(e));
    }
  }
}
