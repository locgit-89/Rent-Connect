import '../core/api_client.dart';
import '../models/billing.dart';

/// H40 (cai dat gia dien/nuoc) + H42 (tinh tien hang thang).
class BillingRepository {
  static Future<OwnerSettings> mySettings() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/owner-settings/mine'),
    (data) => OwnerSettings.fromJson(data as Map<String, dynamic>),
  );

  static Future<OwnerSettings> updateSettings(
    num electricityPrice,
    num waterPrice,
    int billingDay,
  ) => unwrapApi(
    () => ApiClient.instance.dio.put(
      '/api/owner-settings/mine',
      data: {
        'electricityPrice': electricityPrice,
        'waterPrice': waterPrice,
        'billingDay': billingDay,
      },
    ),
    (data) => OwnerSettings.fromJson(data as Map<String, dynamic>),
  );

  static Future<UtilityBill> calculate(
    int contractId, {
    required int month,
    required int year,
    required num electricityOld,
    required num electricityNew,
    required num waterOld,
    required num waterNew,
  }) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/contracts/$contractId/utility-bills/calculate',
      data: {
        'month': month,
        'year': year,
        'electricityOld': electricityOld,
        'electricityNew': electricityNew,
        'waterOld': waterOld,
        'waterNew': waterNew,
      },
    ),
    (data) => UtilityBill.fromJson(data as Map<String, dynamic>),
  );

  static Future<UtilityBill> send(
    int contractId, {
    required int month,
    required int year,
    String? receiptImageUrl,
  }) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/contracts/$contractId/utility-bills/send',
      data: {
        'month': month,
        'year': year,
        'receiptImageUrl': receiptImageUrl,
      },
    ),
    (data) => UtilityBill.fromJson(data as Map<String, dynamic>),
  );
}
