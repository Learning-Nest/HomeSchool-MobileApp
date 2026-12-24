import 'package:homeschooling/core/api_client.dart';
import 'package:homeschooling/models/billing.dart';

class BillingRepository {
  BillingRepository(this._api);

  final ApiClient _api;

  Future<BillingStatus> status(String familyId) async {
    final Object? data = await _api.get('/v1/billing/subscription', query: <String, dynamic>{'family_id': familyId});
    return parseObject(data, BillingStatus.fromJson);
  }

  /// The server checks the token with Google, acknowledges the purchase and returns the new status.
  Future<BillingStatus> verifyPlayPurchase(String familyId, String purchaseToken) async {
    final Object? data = await _api.post(
      '/v1/billing/play/verify',
      body: <String, dynamic>{'family_id': familyId, 'purchase_token': purchaseToken},
    );
    return parseObject(data, BillingStatus.fromJson);
  }
}
