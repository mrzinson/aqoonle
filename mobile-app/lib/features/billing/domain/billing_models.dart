class PaymentRequestModel {
  final int id;
  final String plan;
  final String provider;
  final String currency;
  final double amountUsd;
  final double amountLocal;
  final String senderPhone;
  final String receiverPhone;
  final String ussdCode;
  final String status; // pending, approved, rejected
  final String? adminNote;
  final DateTime createdAt;
  final DateTime? reviewedAt;

  const PaymentRequestModel({
    required this.id,
    required this.plan,
    required this.provider,
    required this.currency,
    required this.amountUsd,
    required this.amountLocal,
    required this.senderPhone,
    required this.receiverPhone,
    required this.ussdCode,
    required this.status,
    this.adminNote,
    required this.createdAt,
    this.reviewedAt,
  });

  factory PaymentRequestModel.fromJson(Map<String, dynamic> json) {
    return PaymentRequestModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      plan: (json['plan'] as String?) ?? 'starter',
      provider: (json['provider'] as String?) ?? 'zaad',
      currency: (json['currency'] as String?) ?? 'USD',
      amountUsd: (json['amount_usd'] as num?)?.toDouble() ?? 0.0,
      amountLocal: (json['amount_local'] as num?)?.toDouble() ?? 0.0,
      senderPhone: (json['sender_phone'] as String?) ?? '',
      receiverPhone: (json['receiver_phone'] as String?) ?? '',
      ussdCode: (json['ussd_code'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'pending',
      adminNote: json['admin_note'] as String?,
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.tryParse(json['reviewed_at'] as String)
          : null,
    );
  }
}

class BillingStatusModel {
  final String plan; // free_trial, starter, plus, pro
  final String planName;
  final double planPriceUsd;
  final double remainingUsd;
  final int remainingPercent;
  final bool isActive;
  final bool isExpired;
  final bool canUseAskAi;
  final bool canUseImages;
  final int messagesUsed;
  final int trialMessagesUsedToday;
  final int trialDailyLimit;
  final DateTime? expiresAt;
  final int daysLeft;
  final String supportWhatsapp;
  final int slshRate;
  final String? activeProvider;
  final PaymentRequestModel? latestPayment;

  const BillingStatusModel({
    required this.plan,
    required this.planName,
    required this.planPriceUsd,
    required this.remainingUsd,
    required this.remainingPercent,
    required this.isActive,
    required this.isExpired,
    required this.canUseAskAi,
    required this.canUseImages,
    required this.messagesUsed,
    required this.trialMessagesUsedToday,
    required this.trialDailyLimit,
    this.expiresAt,
    required this.daysLeft,
    required this.supportWhatsapp,
    this.slshRate = 14000,
    this.activeProvider,
    this.latestPayment,
  });

  /// Effective payment provider for the active subscription (`zaad`, `edahab`, `evc_plus`).
  String? get resolvedProvider {
    if (plan == 'free_trial') return null;
    if (activeProvider != null && activeProvider!.isNotEmpty) {
      return activeProvider;
    }
    if (latestPayment != null && latestPayment!.status == 'approved') {
      return latestPayment!.provider;
    }
    return null;
  }

  static const BillingStatusModel previewFallback = BillingStatusModel(
    plan: 'free_trial',
    planName: 'Free Trial',
    planPriceUsd: 0.0,
    remainingUsd: 0.0,
    remainingPercent: 100,
    isActive: true,
    isExpired: false,
    canUseAskAi: false,
    canUseImages: false,
    messagesUsed: 0,
    trialMessagesUsedToday: 0,
    trialDailyLimit: 5,
    daysLeft: 0,
    supportWhatsapp: '+252637930329',
    slshRate: 14000,
  );

  factory BillingStatusModel.fromJson(Map<String, dynamic> json) {
    final latestJson = json['latest_payment'];
    return BillingStatusModel(
      plan: (json['plan'] as String?) ?? 'free_trial',
      planName: (json['plan_name'] as String?) ?? 'Free Trial',
      planPriceUsd: (json['plan_price_usd'] as num?)?.toDouble() ?? 0.0,
      remainingUsd: (json['remaining_usd'] as num?)?.toDouble() ?? 0.0,
      remainingPercent: (json['remaining_percent'] as num?)?.toInt() ?? 0,
      isActive: (json['is_active'] as bool?) ?? true,
      isExpired: (json['is_expired'] as bool?) ?? false,
      canUseAskAi: (json['can_use_ask_ai'] as bool?) ?? false,
      canUseImages: (json['can_use_images'] as bool?) ?? false,
      messagesUsed: (json['messages_used'] as num?)?.toInt() ?? 0,
      trialMessagesUsedToday:
          (json['trial_messages_used_today'] as num?)?.toInt() ?? 0,
      trialDailyLimit: (json['trial_daily_limit'] as num?)?.toInt() ?? 5,
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'] as String)
          : null,
      daysLeft: (json['days_left'] as num?)?.toInt() ?? 0,
      supportWhatsapp: (json['support_whatsapp'] as String?) ?? '+252637930329',
      slshRate: (json['slsh_rate'] as num?)?.toInt() ?? 14000,
      activeProvider: json['active_provider'] as String?,
      latestPayment: latestJson is Map<String, dynamic>
          ? PaymentRequestModel.fromJson(latestJson)
          : null,
    );
  }
}
