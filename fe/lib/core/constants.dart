/// Cau hinh chung cho toan app. Doi apiBaseUrl cho khop voi IP LAN cua may
/// dang chay backend khi test tren thiet bi that (vd "http://192.168.1.5:8080").
class AppConstants {
  AppConstants._();
//day la ip hien tai:
  /// IP LAN cua may chay backend - dung cho thiet bi that (chi test bang may that).
  static const String apiBaseUrl = "http://192.168.1.25:8080";

  /// Luon suy ra tu apiBaseUrl (doi http-> ws) - khong hardcode rieng de
  /// khoi phai sua 2 noi moi lan doi IP.
  static String get wsUrl => '${apiBaseUrl.replaceFirst('http', 'ws')}/ws';

  /// H1 - mac dinh lay Nha tho Duc Ba lam tam ban do.
  static const double defaultCenterLat = 10.779783;
  static const double defaultCenterLng = 106.699019;
  static const double defaultRadiusKm = 5.0;

  static const double maxFilterRadiusKm = 10.0;
  static const int maxFilterPriceVnd = 10000000;

  /// Anh tra ve tu backend la url tuong doi (vd "/uploads/rooms/x.png") - ghep voi apiBaseUrl de hien thi.
  static String fullUrl(String pathOrUrl) {
    if (pathOrUrl.startsWith('http')) return pathOrUrl;
    return '$apiBaseUrl$pathOrUrl';
  }
}
