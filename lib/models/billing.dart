import 'package:homeschooling/models/json.dart';

/// `GET /v1/billing/subscription`. The server decides access; the app only shows it.
class BillingStatus {
  const BillingStatus({
    required this.familyId,
    required this.enforced,
    required this.state,
    required this.canUse,
    required this.trialEligible,
    required this.trialDays,
    required this.productId,
    this.accessEndsAt,
    this.graceEndsAt,
    this.basePlanId,
  });

  final String familyId;

  /// False until billing is switched on: the app then shows nothing about plans.
  final bool enforced;

  /// active | trial | comp | grace | view_only
  final String state;
  final bool canUse;
  final bool trialEligible;
  final int trialDays;
  final String productId;
  final DateTime? accessEndsAt;
  final DateTime? graceEndsAt;

  /// Base plan of the running paid plan. Buying a different one is a plan switch in Google Play.
  final String? basePlanId;

  static BillingStatus fromJson(Map<String, dynamic> j) => BillingStatus(
        familyId: reqString(j, 'family_id'),
        enforced: boolOr(j, 'enforced'),
        state: reqString(j, 'state'),
        canUse: boolOr(j, 'can_use', fallback: true),
        trialEligible: boolOr(j, 'trial_eligible'),
        trialDays: optInt(j, 'trial_days') ?? 30,
        productId: reqString(j, 'product_id'),
        accessEndsAt: optDateTime(j, 'access_ends_at'),
        graceEndsAt: optDateTime(j, 'grace_ends_at'),
        basePlanId: optString(j, 'base_plan_id'),
      );

  /// Whole days until [accessEndsAt], rounded up; null when there is no end date.
  int? daysLeft(DateTime now) {
    final DateTime? end = accessEndsAt;
    if (end == null) return null;
    final int seconds = end.difference(now).inSeconds;
    return seconds <= 0 ? 0 : (seconds / Duration.secondsPerDay).ceil();
  }

  /// When parent screens should carry a reminder: paused, in grace, or ending within a week.
  bool needsAttention(DateTime now) {
    if (!enforced) return false;
    if (state == 'view_only' || state == 'grace') return true;
    final int? days = daysLeft(now);
    return days != null && days <= 7;
  }
}
