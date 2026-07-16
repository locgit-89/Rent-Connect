import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Luu JWT access token sau khi xac thuc OTP thanh cong (H5 -> H8).
class TokenStorage {
  TokenStorage._();

  static final TokenStorage instance = TokenStorage._();

  final _storage = const FlutterSecureStorage();
  static const _tokenKey = 'access_token';

  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<void> clear() => _storage.delete(key: _tokenKey);
}
