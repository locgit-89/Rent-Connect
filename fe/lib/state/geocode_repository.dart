import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

/// Geocode dia chi bang Nominatim (OpenStreetMap, mien phi, khong can API key).
/// Dung cho o tim kiem "bang AI" o H1/H10 (giai doan dau: heuristic + geocode,
/// chua goi LLM that - xem CLAUDE.md goc) va autocomplete dia chi o H28
/// (Loi 2/3 - bo pin-drop, bat buoc geocode dia chi khi luu phong).
class GeocodeRepository {
  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://nominatim.openstreetmap.org',
      headers: {'User-Agent': 'rentfull-app/1.0'},
    ),
  );

  static Future<LatLng?> geocode(String query) async {
    final results = await suggest(query, limit: 1);
    return results.isEmpty ? null : results.first.location;
  }

  /// H28 - goi y dia chi khi chu nha go vao o Dia chi, tra ve toi da [limit]
  /// ket qua kem toa do de khong con phai tha ghim thu cong.
  ///
  /// Loi (2026-07-13): Nominatim/OSM thuong khong khop duoc so nha (chi khop
  /// toi muc duong) va con giu ten quan/huyen/TP cu (vd "Thu Duc") du cai
  /// cach hanh chinh 2025 da sap nhap - display_name goc bi thieu so nha
  /// nguoi dung go va/hoac hien don vi hanh chinh sai. Da sua: chi nhan ket
  /// qua co ma ISO3166-2-lvl4 dung la TP.HCM (loai bo ca cac ket qua lech
  /// tinh khac lot qua vi bounding box hinh chu nhat), roi tu dung lai chuoi
  /// hien thi tu duong + phuong + so nha (uu tien so nha Nominatim tra ve,
  /// neu khong co thi lay tu so dau cau go cua nguoi dung).
  static Future<List<AddressSuggestion>> suggest(
    String query, {
    int limit = 5,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];
    try {
      final res = await _dio.get(
        '/search',
        queryParameters: {
          'q': trimmed,
          'format': 'json',
          'addressdetails': 1,
          'limit': limit,
          'countrycodes': 'vn',
          // Loi 2 - gioi han ket qua trong khu vuc TP.HCM (dung yeu cau dac
          // ta app), tranh khop nham dia danh trung ten o tinh khac (vd
          // "Cho Ben Thanh" tra ve ca 1 ket qua o Nha Trang) khien phong
          // duoc luu ngoai ban kinh loc mac dinh cua ban do.
          'viewbox': '106.35,11.16,107.03,10.35',
          'bounded': 1,
        },
      );
      final list = res.data as List<dynamic>;
      final fallbackHouseNumber = RegExp(
        r'^(\d+[A-Za-z]?)\b',
      ).firstMatch(trimmed)?.group(1);
      return list
          .map(
            (e) => AddressSuggestion.fromJson(
              e as Map<String, dynamic>,
              fallbackHouseNumber: fallbackHouseNumber,
            ),
          )
          .whereType<AddressSuggestion>()
          .toList();
    } catch (_) {
      return [];
    }
  }
}

/// Ma ISO3166-2-lvl4 cua Thanh pho Ho Chi Minh sau sap nhap hanh chinh 2025 -
/// dung de loai ket qua bi lech sang tinh/thanh khac (xem AddressSuggestion.fromJson).
const String _hcmcIsoCode = 'VN-SG';

class AddressSuggestion {
  final String displayName;
  final LatLng location;

  AddressSuggestion({required this.displayName, required this.location});

  /// Tra ve null neu ket qua khong xac dinh duoc la thuoc TP.HCM (ma hanh
  /// chinh khac [_hcmcIsoCode]) - loai bo hoan toan thay vi hien thi sai vi tri.
  static AddressSuggestion? fromJson(
    Map<String, dynamic> json, {
    String? fallbackHouseNumber,
  }) {
    final lat = double.parse(json['lat'] as String);
    final lon = double.parse(json['lon'] as String);
    final address = json['address'] as Map<String, dynamic>?;
    if (address == null || address['ISO3166-2-lvl4'] != _hcmcIsoCode) {
      return null;
    }

    final road = address['road'] as String?;
    if (road == null) {
      // Khong co ten duong (vd ket qua la 1 POI/toa nha) - khong du du lieu
      // de tu dung lai chuoi dia chi gon gang, dung nguyen display_name.
      return AddressSuggestion(
        displayName: json['display_name'] as String,
        location: LatLng(lat, lon),
      );
    }

    final houseNumber = address['house_number'] as String? ?? fallbackHouseNumber;
    final ward =
        address['suburb'] as String? ??
        address['city_district'] as String? ??
        address['quarter'] as String? ??
        address['village'] as String? ??
        address['neighbourhood'] as String?;
    final streetPart = houseNumber != null ? '$houseNumber $road' : road;
    final parts = [streetPart, ?ward, 'Ho Chi Minh City'];

    return AddressSuggestion(
      displayName: parts.join(', '),
      location: LatLng(lat, lon),
    );
  }

  @override
  String toString() => displayName;
}
