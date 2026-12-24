import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:homeschooling/core/api_exception.dart';
import 'package:homeschooling/models/billing.dart';
import 'package:homeschooling/state/auth_providers.dart';
import 'package:homeschooling/state/environment.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

/// The family's access, or null when it cannot be read (signed out, offline, or a build without billing).
/// Nothing is blocked on a null: the server is what refuses.
final billingStatusProvider = FutureProvider.autoDispose<BillingStatus?>((Ref ref) async {
  final String? familyId = ref.watch(authProvider.select((AuthState s) => s.family?.familyId));
  if (familyId == null) return null;
  final repository = ref.read(environmentProvider).billingRepository;
  if (repository == null) return null;
  try {
    return await repository.status(familyId);
  } on ApiException {
    return null;
  }
});

/// One prepaid base plan as Google Play sells it (price and currency come from Play, never from the app).
class PlanOption {
  const PlanOption({required this.basePlanId, required this.price, required this.months, required this.details});

  final String basePlanId;
  final String price;

  /// From the Play billing period (P1M, P3M, P1Y); 0 when unknown.
  final int months;
  final GooglePlayProductDetails details;
}

enum PurchaseNotice { pending, done, failed, unavailable }

class PurchaseState {
  const PurchaseState({this.plans = const <PlanOption>[], this.loading = false, this.busy = false, this.notice, this.error});

  final List<PlanOption> plans;
  final bool loading;
  final bool busy;
  final PurchaseNotice? notice;
  final ApiException? error;

  PurchaseState copyWith({
    List<PlanOption>? plans,
    bool? loading,
    bool? busy,
    PurchaseNotice? notice,
    ApiException? error,
    bool clearMessages = false,
  }) {
    return PurchaseState(
      plans: plans ?? this.plans,
      loading: loading ?? this.loading,
      busy: busy ?? this.busy,
      notice: clearMessages ? null : (notice ?? this.notice),
      error: clearMessages ? null : (error ?? this.error),
    );
  }
}

int _months(String isoPeriod) {
  final RegExpMatch? m = RegExp(r'^P(\d+)([MY])$').firstMatch(isoPeriod);
  if (m == null) return 0;
  return int.parse(m.group(1)!) * (m.group(2) == 'Y' ? 12 : 1);
}

/// Talks to Google Play. Every purchase is confirmed by our server before it counts.
class PurchaseNotifier extends Notifier<PurchaseState> {
  StreamSubscription<List<PurchaseDetails>>? _updates;

  InAppPurchase get _store => InAppPurchase.instance;

  @override
  PurchaseState build() {
    ref.onDispose(() => _updates?.cancel());
    return const PurchaseState();
  }

  /// Called when the billing screen opens: lists the plans and re-confirms anything bought but not yet recorded.
  Future<void> load(BillingStatus status) async {
    state = state.copyWith(loading: true, clearMessages: true);
    try {
      _updates ??= _store.purchaseStream.listen(_onPurchases);
      if (!await _store.isAvailable()) {
        state = state.copyWith(loading: false, notice: PurchaseNotice.unavailable);
        return;
      }
      final ProductDetailsResponse response = await _store.queryProductDetails(<String>{status.productId});
      final List<PlanOption> plans = <PlanOption>[];
      for (final ProductDetails product in response.productDetails) {
        if (product is! GooglePlayProductDetails || product.subscriptionIndex == null) continue;
        final offer = product.productDetails.subscriptionOfferDetails![product.subscriptionIndex!];
        if (offer.offerId != null) continue; // base plans only
        plans.add(PlanOption(
          basePlanId: offer.basePlanId,
          price: product.price,
          months: _months(offer.pricingPhases.first.billingPeriod),
          details: product,
        ));
      }
      plans.sort((PlanOption a, PlanOption b) => a.months.compareTo(b.months));
      state = state.copyWith(loading: false, plans: plans, notice: plans.isEmpty ? PurchaseNotice.unavailable : null);
      for (final GooglePlayPurchaseDetails purchase in await _ownedPurchases()) {
        if (purchase.billingClientPurchase.purchaseState == PurchaseStateWrapper.purchased) {
          await _confirm(purchase, quiet: true);
        }
      }
    } catch (_) {
      state = state.copyWith(loading: false, notice: PurchaseNotice.unavailable);
    }
  }

  Future<List<GooglePlayPurchaseDetails>> _ownedPurchases() async {
    final addition = _store.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
    return (await addition.queryPastPurchases()).pastPurchases;
  }

  Future<void> buy(PlanOption plan, BillingStatus status) async {
    state = state.copyWith(busy: true, clearMessages: true);
    try {
      // Topping up the same plan is an ordinary purchase. Moving to another plan while one is running has to
      // name the old purchase (Play allows only "charge full price" for prepaid plans).
      ChangeSubscriptionParam? change;
      if (status.basePlanId != null && status.basePlanId != plan.basePlanId) {
        for (final GooglePlayPurchaseDetails old in await _ownedPurchases()) {
          if (old.productID == status.productId) {
            change = ChangeSubscriptionParam(oldPurchaseDetails: old, replacementMode: ReplacementMode.chargeFullPrice);
            break;
          }
        }
      }
      final bool launched = await _store.buyNonConsumable(
        purchaseParam: GooglePlayPurchaseParam(
          productDetails: plan.details,
          applicationUserName: status.familyId,
          changeSubscriptionParam: change,
        ),
      );
      if (!launched) state = state.copyWith(busy: false, notice: PurchaseNotice.failed);
    } catch (_) {
      state = state.copyWith(busy: false, notice: PurchaseNotice.failed);
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final PurchaseDetails purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          state = state.copyWith(busy: false, notice: PurchaseNotice.pending);
        case PurchaseStatus.canceled:
          state = state.copyWith(busy: false, clearMessages: true);
        case PurchaseStatus.error:
          state = state.copyWith(busy: false, notice: PurchaseNotice.failed);
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _confirm(purchase, quiet: purchase.status == PurchaseStatus.restored);
      }
    }
  }

  /// [quiet] is for purchases found on the device rather than just made: a failure there is not worth a message.
  Future<void> _confirm(PurchaseDetails purchase, {required bool quiet}) async {
    final String? familyId = ref.read(authProvider).family?.familyId;
    final repository = ref.read(environmentProvider).billingRepository;
    if (familyId == null || repository == null) return;
    try {
      await repository.verifyPlayPurchase(familyId, purchase.verificationData.serverVerificationData);
      ref.invalidate(billingStatusProvider);
      state = state.copyWith(busy: false, notice: quiet ? null : PurchaseNotice.done);
      // The server has already acknowledged it; this only clears the plugin's own queue.
      if (purchase.pendingCompletePurchase) {
        try {
          await _store.completePurchase(purchase);
        } catch (_) {}
      }
    } on ApiException catch (e) {
      // Left unacknowledged on purpose: it is sent again the next time this screen opens, and the server's
      // scheduled job also retries it.
      state = state.copyWith(busy: false, error: quiet ? null : e);
    }
  }
}

final NotifierProvider<PurchaseNotifier, PurchaseState> purchaseProvider =
    NotifierProvider<PurchaseNotifier, PurchaseState>(PurchaseNotifier.new);
