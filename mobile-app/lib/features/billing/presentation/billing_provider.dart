import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/session_provider.dart';
import '../data/billing_api_service.dart';
import '../domain/billing_models.dart';

class BillingNotifier extends StateNotifier<BillingStatusModel> {
  BillingNotifier() : super(BillingStatusModel.previewFallback) {
    _init();
  }

  Future<void> _init() async {
    final cached = await BillingApiService.instance.loadCachedStatus();
    if (cached != null) {
      state = cached;
    }
    await refresh();
  }

  Future<void> refresh() async {
    final latest = await BillingApiService.instance.fetchStatus();
    if (latest != null) {
      state = latest;
    }
  }

  Future<void> resetOnLogout() async {
    await BillingApiService.instance.clearCachedStatus();
    state = BillingStatusModel.previewFallback;
  }
}

final billingProvider =
    StateNotifierProvider<BillingNotifier, BillingStatusModel>(
  (ref) {
    final notifier = BillingNotifier();
    ref.listen<bool>(
      studentProvider.select((s) => s.isLoggedIn),
      (prev, next) {
        if (next == true && prev != true) {
          notifier.refresh();
        } else if (next == false && prev == true) {
          notifier.resetOnLogout();
        }
      },
    );
    return notifier;
  },
);
