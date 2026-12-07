import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/billing_api_service.dart';
import '../domain/billing_models.dart';

class BillingNotifier extends StateNotifier<BillingStatusModel> {
  BillingNotifier() : super(BillingStatusModel.previewFallback) {
    refresh();
  }

  Future<void> refresh() async {
    final latest = await BillingApiService.instance.fetchStatus();
    state = latest;
  }
}

final billingProvider =
    StateNotifierProvider<BillingNotifier, BillingStatusModel>(
  (ref) => BillingNotifier(),
);
