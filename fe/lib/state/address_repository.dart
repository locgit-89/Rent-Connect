import '../core/api_client.dart';
import '../models/address.dart';

/// H28B - danh sach dia chi cua chu nha, dung lam dropdown khi them phong o H28.
class AddressRepository {
  static Future<List<Address>> mine() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/addresses/mine'),
    (data) => (data as List<dynamic>)
        .map((e) => Address.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  /// H28B nut "Xong" - backend tu geocode lai [address] va tu choi neu khong
  /// khop duoc voi ban do (ApiException voi message tuong ung se duoc nem ra).
  static Future<Address> create({
    required String label,
    required String address,
  }) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/addresses',
      data: {'label': label, 'address': address},
    ),
    (data) => Address.fromJson(data as Map<String, dynamic>),
  );

  /// H28B (nut Sua) - cap nhat 1 dia chi da luu, backend geocode lai toa do.
  static Future<Address> update(
    int id, {
    required String label,
    required String address,
  }) => unwrapApi(
    () => ApiClient.instance.dio.put(
      '/api/addresses/$id',
      data: {'label': label, 'address': address},
    ),
    (data) => Address.fromJson(data as Map<String, dynamic>),
  );

  /// H28B (nut Xoa) - backend tu choi (ApiException) neu dia chi con phong.
  static Future<void> delete(int id) =>
      unwrapApi(() => ApiClient.instance.dio.delete('/api/addresses/$id'), (_) {});
}
