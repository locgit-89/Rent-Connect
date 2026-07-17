import 'user.dart';

class OtpChallenge {
  final String pendingToken;
  final String otpCode;
  final int expiresInSeconds;

  OtpChallenge({
    required this.pendingToken,
    required this.otpCode,
    required this.expiresInSeconds,
  });

  factory OtpChallenge.fromJson(Map<String, dynamic> json) => OtpChallenge(
    pendingToken: json['pendingToken'] as String,
    otpCode: json['otpCode'] as String,
    expiresInSeconds: json['expiresInSeconds'] as int,
  );
}

class AuthResult {
  final String token;
  final AppUser user;

  AuthResult({required this.token, required this.user});

  factory AuthResult.fromJson(Map<String, dynamic> json) => AuthResult(
    token: json['token'] as String,
    user: AppUser.fromJson(json['user'] as Map<String, dynamic>),
  );
}

/// matched=false + maxAttemptsReached=true => FE tu dong chuyen sang H7.
/// matched=false + maxAttemptsReached=false => hien "Bạn đã nhập sai lần {attempts}" (H6).
class OtpVerifyResult {
  final bool matched;
  final int attempts;
  final int maxAttempts;
  final bool maxAttemptsReached;
  final AuthResult? auth;

  OtpVerifyResult({
    required this.matched,
    required this.attempts,
    required this.maxAttempts,
    required this.maxAttemptsReached,
    this.auth,
  });

  factory OtpVerifyResult.fromJson(Map<String, dynamic> json) =>
      OtpVerifyResult(
        matched: json['matched'] as bool,
        attempts: json['attempts'] as int,
        maxAttempts: json['maxAttempts'] as int,
        maxAttemptsReached: json['maxAttemptsReached'] as bool,
        auth: json['auth'] != null
            ? AuthResult.fromJson(json['auth'] as Map<String, dynamic>)
            : null,
      );
}
