import 'package:dio/dio.dart';

import '../core/api_client.dart';

/// Upload avatar (H9) hoac anh phong (H28), tra ve url tuong doi (/uploads/...).
Future<String> uploadFile(String path, String type) async {
  final formData = FormData.fromMap({
    'type': type,
    'file': await MultipartFile.fromFile(path),
  });
  return unwrapApi(
    () => ApiClient.instance.dio.post('/api/uploads', data: formData),
    (data) => data['url'] as String,
  );
}
