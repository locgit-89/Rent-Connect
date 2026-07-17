import '../core/api_client.dart';
import '../models/rating.dart';

/// H22 - danh gia sao.
class RatingRepository {
  static Future<RatingSummary> summary(int roomId) => unwrapApi(
    () => ApiClient.instance.dio.get('/api/rooms/$roomId/rating'),
    (data) => RatingSummary.fromJson(data as Map<String, dynamic>),
  );

  static Future<RatingSummary> rate(int roomId, int stars) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/rooms/$roomId/rating',
      data: {'stars': stars},
    ),
    (data) => RatingSummary.fromJson(data as Map<String, dynamic>),
  );
}
