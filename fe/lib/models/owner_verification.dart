/// yeu cau 1 - ho so xac thuc danh tinh chu nha (mock eKYC).
class OwnerVerification {
  final int id;
  final int userId;
  final String userName;
  final String userPhone;
  final String fullName;
  final String citizenId;
  final String citizenAddress;
  final String bankAccountNumber;
  final String idFrontUrl;
  final String idBackUrl;
  final String status; // PENDING | VERIFIED | REJECTED
  final bool? documentValid;
  final String? ocrName;
  final String? ocrCitizenId;
  final String? ocrAddress;
  final bool? bankMatched;
  final String? rejectReason;
  final DateTime? reviewedAt;
  final DateTime createdAt;

  OwnerVerification({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userPhone,
    required this.fullName,
    required this.citizenId,
    required this.citizenAddress,
    required this.bankAccountNumber,
    required this.idFrontUrl,
    required this.idBackUrl,
    required this.status,
    this.documentValid,
    this.ocrName,
    this.ocrCitizenId,
    this.ocrAddress,
    this.bankMatched,
    this.rejectReason,
    this.reviewedAt,
    required this.createdAt,
  });

  factory OwnerVerification.fromJson(Map<String, dynamic> json) =>
      OwnerVerification(
        id: json['id'] as int,
        userId: json['userId'] as int,
        userName: json['userName'] as String,
        userPhone: json['userPhone'] as String,
        fullName: json['fullName'] as String,
        citizenId: json['citizenId'] as String,
        citizenAddress: json['citizenAddress'] as String,
        bankAccountNumber: json['bankAccountNumber'] as String,
        idFrontUrl: json['idFrontUrl'] as String,
        idBackUrl: json['idBackUrl'] as String,
        status: json['status'] as String,
        documentValid: json['documentValid'] as bool?,
        ocrName: json['ocrName'] as String?,
        ocrCitizenId: json['ocrCitizenId'] as String?,
        ocrAddress: json['ocrAddress'] as String?,
        bankMatched: json['bankMatched'] as bool?,
        rejectReason: json['rejectReason'] as String?,
        reviewedAt: json['reviewedAt'] == null
            ? null
            : DateTime.parse(json['reviewedAt'] as String).toLocal(),
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      );
}

/// Nang cap (2026-07-16) - ket qua "quet truoc" CCCD (khong phai buoc xac
/// thuc chinh thuc), dung de tu dien form + hien anh chan dung cat rieng.
class IdCardScanResult {
  final String ocrName;
  final String ocrCitizenId;
  final String ocrAddress;
  final String? portraitUrl;

  IdCardScanResult({
    required this.ocrName,
    required this.ocrCitizenId,
    required this.ocrAddress,
    this.portraitUrl,
  });

  factory IdCardScanResult.fromJson(Map<String, dynamic> json) =>
      IdCardScanResult(
        ocrName: json['ocrName'] as String? ?? '',
        ocrCitizenId: json['ocrCitizenId'] as String? ?? '',
        ocrAddress: json['ocrAddress'] as String? ?? '',
        portraitUrl: json['portraitUrl'] as String?,
      );
}
