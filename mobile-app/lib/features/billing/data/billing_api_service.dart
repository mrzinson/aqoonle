import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/auth_api_service.dart';
import '../domain/billing_models.dart';

class BillingPlanSpec {
  final String id;
  final String name;
  final double priceUsd;
  final String periodLabel;
  final String summary;
  final List<String> features;

  const BillingPlanSpec({
    required this.id,
    required this.name,
    required this.priceUsd,
    required this.periodLabel,
    required this.summary,
    required this.features,
  });
}

class PaymentProviderSpec {
  final String id;
  final String label;
  final String receiverPhone;
  final bool supportsShilling;

  const PaymentProviderSpec({
    required this.id,
    required this.label,
    required this.receiverPhone,
    required this.supportsShilling,
  });
}

class BillingApiService {
  BillingApiService._();
  static final BillingApiService instance = BillingApiService._();

  static const int slshRate = 14000;

  static const List<BillingPlanSpec> plans = [
    BillingPlanSpec(
      id: 'starter',
      name: 'Starter',
      priceUsd: 0.50,
      periodLabel: '7 maalmood',
      summary: 'AI Study Chat + Sawirro (Weekly)',
      features: [
        'AI Study Chat + Sawirro',
        'Study Coach (Basic)',
        'Shaqeeya 7 maalmood',
      ],
    ),
    BillingPlanSpec(
      id: 'plus',
      name: 'Plus',
      priceUsd: 2.00,
      periodLabel: '30 maalmood',
      summary: '100% Ad-Free · Books, Exams & Ask Aqoonle',
      features: [
        '100% Ad-Free (Xayaysiin la’aan)',
        'Ask Aqoonle gudaha Books & Exams',
        'Study Coach & Past Exams (2021–2025)',
      ],
    ),
    BillingPlanSpec(
      id: 'pro',
      name: 'Pro',
      priceUsd: 5.99,
      periodLabel: '45 maalmood',
      summary: '100% Ad-Free · Model Ugu Sareeya + Wax Walba',
      features: [
        'Wax walba oo Plus ku jira (45 maalmood)',
        'Model-ka AI ee ugu caqliga badan',
        'Multi-Templates + Adaptive + Poster Card',
      ],
    ),
  ];

  static const List<PaymentProviderSpec> providers = [
    PaymentProviderSpec(
      id: 'zaad',
      label: 'Zaad',
      receiverPhone: '637930329',
      supportsShilling: true,
    ),
    PaymentProviderSpec(
      id: 'edahab',
      label: 'eDahab',
      receiverPhone: '659119779',
      supportsShilling: true,
    ),
    PaymentProviderSpec(
      id: 'evc_plus',
      label: 'EVC Plus',
      receiverPhone: '637930329',
      supportsShilling: false,
    ),
  ];

  static String buildUssdCode({
    required double priceUsd,
    required String providerId,
    required String currency,
  }) {
    final isSlsh = currency == 'SLSH';
    final amountStr = isSlsh
        ? '${(priceUsd * slshRate).round()}'
        : (priceUsd == priceUsd.roundToDouble()
            ? '${priceUsd.toInt()}'
            : priceUsd.toString());

    switch (providerId) {
      case 'zaad':
        return isSlsh
            ? '*220*637930329*$amountStr#'
            : '*880*637930329*$amountStr#';
      case 'edahab':
        return isSlsh
            ? '*770*659119779*$amountStr#'
            : '*110*659119779*$amountStr#';
      case 'evc_plus':
      default:
        return '*712*637930329*$amountStr#';
    }
  }

  Dio _buildDio(String? token) => Dio(
        BaseOptions(
          baseUrl: AuthApiService.baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
          headers: {
            'Content-Type': 'application/json',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
        ),
      );

  static const _cacheKey = 'aqoonle_billing_status_json';

  Future<BillingStatusModel?> loadCachedStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return BillingStatusModel.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> clearCachedStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
    } catch (_) {}
  }

  Future<BillingStatusModel?> fetchStatus() async {
    if (!AuthApiService.isConfigured) {
      return BillingStatusModel.previewFallback;
    }
    final token = await AuthApiService.instance.getToken();
    if (token == null || token.isEmpty) {
      return null;
    }
    final dio = _buildDio(token);
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final res = await dio.get<Map<String, dynamic>>('/v1/billing/status');
        if (res.data != null) {
          final model = BillingStatusModel.fromJson(res.data!);
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_cacheKey, jsonEncode(res.data!));
          } catch (_) {}
          return model;
        }
      } catch (_) {
        if (attempt == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }
    }
    return null;
  }

  Future<List<PaymentRequestModel>> fetchPayments() async {
    if (!AuthApiService.isConfigured) return const [];
    final token = await AuthApiService.instance.getToken();
    if (token == null || token.isEmpty) return const [];
    final dio = _buildDio(token);
    try {
      final res = await dio.get<List<dynamic>>('/v1/billing/payments');
      return (res.data ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PaymentRequestModel.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<PaymentRequestModel> submitPayment({
    required String plan,
    required String provider,
    required String currency,
    required String senderPhone,
  }) async {
    final token = await AuthApiService.instance.getToken();
    if (token == null || token.isEmpty) {
      throw const ApiFailure('Fadlan marka hore gal akoonkaaga.');
    }
    final dio = _buildDio(token);
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final res = await dio.post<Map<String, dynamic>>(
          '/v1/billing/payments',
          data: {
            'plan': plan,
            'provider': provider,
            'currency': currency,
            'sender_phone': senderPhone.trim(),
          },
        );
        return PaymentRequestModel.fromJson(res.data ?? const {});
      } on DioException catch (e) {
        final status = e.response?.statusCode ?? 0;
        if (attempt == 0 && (status >= 500 || status == 0)) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          continue;
        }
        final data = e.response?.data;
        final msg = data is Map<String, dynamic>
            ? ((data['detail'] as String?) ?? (data['message'] as String?))
            : null;
        throw ApiFailure(
          msg ?? 'Dalabka lama diri karin (HTTP $status). Dib iskugu day.',
        );
      }
    }
    throw const ApiFailure('Dalabka lama diri karin. Dib iskugu day.');
  }
}
