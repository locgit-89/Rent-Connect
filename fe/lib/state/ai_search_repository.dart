import '../core/api_client.dart';
import '../models/ai_search_result.dart';

/// Yeu cau 1 (H10) - tim kiem bang AI: backend goi Claude API de phan tich
/// cau tim kiem tu do (dia diem/gia/khoang cach/tien ich) roi tra ve phong
/// phu hop nhat (trong khu vuc dang xem, hoac o xa hon neu khu vuc nay khong
/// co phong phu hop).
class AiSearchRepository {
  static Future<AiSearchResult> search({
    required String query,
    double? lat,
    double? lng,
    double? radiusKm,
  }) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/search/ai',
      data: {
        'query': query,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (radiusKm != null) 'radiusKm': radiusKm,
      },
    ),
    (data) => AiSearchResult.fromJson(data as Map<String, dynamic>),
  );
}
