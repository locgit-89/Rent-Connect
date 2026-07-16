import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../models/owner_verification.dart';

/// yeu cau 1 - xac thuc danh tinh chu nha lan dau (mock eKYC).
class OwnerVerificationRepository {
  static Future<OwnerVerification?> me() => unwrapApi(
    () => ApiClient.instance.dio.get('/api/owner-verifications/me'),
    (data) => data == null
        ? null
        : OwnerVerification.fromJson(data as Map<String, dynamic>),
  );

  /// Nang cap (2026-07-16) - quet truoc CCCD ngay khi vua chon anh de tu
  /// dien ho ten/so CCCD/dia chi + lay anh chan dung cat rieng (neu co).
  static Future<IdCardScanResult> scan({
    required String idFrontPath,
    String? idBackPath,
  }) async {
    final formData = FormData.fromMap({
      'idFront': await MultipartFile.fromFile(idFrontPath),
      if (idBackPath != null) 'idBack': await MultipartFile.fromFile(idBackPath),
    });
    return unwrapApi(
      () => ApiClient.instance.dio.post(
        '/api/owner-verifications/scan',
        data: formData,
      ),
      (data) => IdCardScanResult.fromJson(data as Map<String, dynamic>),
    );
  }

  static Future<OwnerVerification> submit({
    required String fullName,
    required String citizenId,
    required String citizenAddress,
    required String bankAccountNumber,
    required bool termsAccepted,
    required String idFrontPath,
    required String idBackPath,
  }) async {
    final formData = FormData.fromMap({
      'fullName': fullName,
      'citizenId': citizenId,
      'citizenAddress': citizenAddress,
      'bankAccountNumber': bankAccountNumber,
      'termsAccepted': termsAccepted,
      'idFront': await MultipartFile.fromFile(idFrontPath),
      'idBack': await MultipartFile.fromFile(idBackPath),
    });
    return unwrapApi(
      () => ApiClient.instance.dio.post(
        '/api/owner-verifications',
        data: formData,
      ),
      (data) => OwnerVerification.fromJson(data as Map<String, dynamic>),
    );
  }
}
