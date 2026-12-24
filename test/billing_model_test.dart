import 'package:flutter_test/flutter_test.dart';
import 'package:homeschooling/models/billing.dart';

BillingStatus _status(String state, {bool enforced = true, String? endsAt}) => BillingStatus.fromJson(<String, dynamic>{
      'family_id': 'f1',
      'enforced': enforced,
      'state': state,
      'can_use': state != 'view_only',
      'trial_eligible': false,
      'trial_days': 30,
      'product_id': 'family',
      'access_ends_at': endsAt,
    });

void main() {
  final DateTime now = DateTime.utc(2026, 12, 24, 12);

  test('days left are rounded up and never negative', () {
    expect(_status('trial', endsAt: '2026-12-25T00:00:00Z').daysLeft(now), 1);
    expect(_status('trial', endsAt: '2026-12-31T13:00:00Z').daysLeft(now), 8);
    expect(_status('view_only', endsAt: '2026-12-01T00:00:00Z').daysLeft(now), 0);
    expect(_status('view_only').daysLeft(now), isNull);
  });

  test('the reminder shows only when billing is on and access is ending or over', () {
    expect(_status('trial', endsAt: '2027-01-20T00:00:00Z').needsAttention(now), isFalse);
    expect(_status('active', endsAt: '2026-12-29T00:00:00Z').needsAttention(now), isTrue);
    expect(_status('grace', endsAt: '2026-12-23T00:00:00Z').needsAttention(now), isTrue);
    expect(_status('view_only').needsAttention(now), isTrue);
    expect(_status('view_only', enforced: false).needsAttention(now), isFalse);
  });
}
