import 'package:dio/dio.dart';

import 'constants.dart';
import 'token_storage.dart';

/// Loi nghiep vu tra ve tu backend (ApiResponse.error trong GlobalExceptionHandler).
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._() {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConstants.apiBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await TokenStorage.instance.readToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  static final ApiClient instance = ApiClient._();

  late final Dio dio;
}

/// Boc goi ApiResponse{success,message,data} cua backend, nem ApiException khi that bai.
Future<T> unwrapApi<T>(
  Future<Response> Function() call,
  T Function(dynamic data) parse,
) async {
  try {
    final res = await call();
    final body = res.data as Map<String, dynamic>;
    if (body['success'] == true) {
      return parse(body['data']);
    }
    throw ApiException(body['message'] as String? ?? 'Unknown error');
  } on DioException catch (e) {
    final data = e.response?.data;
    final statusCode = e.response?.statusCode;
    if (data is Map && data['message'] != null) {
      throw ApiException(data['message'] as String, statusCode: statusCode);
    }
    throw ApiException(
      'Could not connect to the server',
      statusCode: statusCode,
    );
  }
}
