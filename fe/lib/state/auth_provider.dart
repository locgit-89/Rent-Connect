import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/token_storage.dart';
import '../core/ws_client.dart';
import '../models/auth.dart';
import '../models/user.dart';

sealed class AuthState {
  const AuthState();
}

class AuthUnknown extends AuthState {
  const AuthUnknown();
}

class AuthLoggedOut extends AuthState {
  const AuthLoggedOut();
}

class AuthLoggedIn extends AuthState {
  final AppUser user;
  const AuthLoggedIn(this.user);
}

/// H4-H9: dang ky/dang nhap/OTP/profile. Xem be/rentbe/CLAUDE.md cho luong day du.
class AuthController extends StateNotifier<AuthState> {
  AuthController() : super(const AuthUnknown()) {
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    // Loi 1 - flutter_secure_storage doc Android Keystore, tren mot so thiet
    // bi (Keystore hong sau nhieu lan cai/go app, ROM tuy bien...) lenh nay co
    // the treo vo han hoac nem loi. Truoc day khong co try/catch/timeout bao
    // quanh dong nay -> state ket dinh mai o AuthUnknown, man hinh chi hien
    // vong xoay loading vinh vien khong co thong bao gi (khong anh huong thiet
    // bi doc binh thuong, chi anh huong dung thiet bi bi loi Keystore).
    final token = await _readTokenSafely();
    if (token == null) {
      state = const AuthLoggedOut();
      return;
    }
    try {
      final user = await unwrapApi(
        () => ApiClient.instance.dio.get('/api/users/me'),
        (data) => AppUser.fromJson(data as Map<String, dynamic>),
      );
      state = AuthLoggedIn(user);
      await AppWsClient.instance.connect();
    } catch (_) {
      await _clearTokenSafely();
      state = const AuthLoggedOut();
    }
  }

  Future<String?> _readTokenSafely() async {
    try {
      return await TokenStorage.instance.readToken().timeout(
        const Duration(seconds: 5),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _clearTokenSafely() async {
    try {
      await TokenStorage.instance.clear().timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  /// H4 - tra ve OtpChallenge de man hinh dieu huong sang H5.
  Future<OtpChallenge> register(String name, String phone) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/auth/register',
      data: {'name': name, 'phone': phone},
    ),
    (data) => OtpChallenge.fromJson(data as Map<String, dynamic>),
  );

  /// H7 - tra ve OtpChallenge (so da dang ky) hoac nem ApiException (chua dang ky -> H4).
  Future<OtpChallenge> login(String phone) => unwrapApi(
    () =>
        ApiClient.instance.dio.post('/api/auth/login', data: {'phone': phone}),
    (data) => OtpChallenge.fromJson(data as Map<String, dynamic>),
  );

  Future<OtpChallenge> resendOtp(String pendingToken) => unwrapApi(
    () => ApiClient.instance.dio.post(
      '/api/auth/resend-otp',
      data: {'pendingToken': pendingToken},
    ),
    (data) => OtpChallenge.fromJson(data as Map<String, dynamic>),
  );

  /// H5/H6 - xac thuc OTP. Neu khop se tu dong luu token va chuyen state sang loggedIn (H8).
  Future<OtpVerifyResult> verifyOtp(String pendingToken, String code) async {
    final result = await unwrapApi(
      () => ApiClient.instance.dio.post(
        '/api/auth/verify-otp',
        data: {'pendingToken': pendingToken, 'code': code},
      ),
      (data) => OtpVerifyResult.fromJson(data as Map<String, dynamic>),
    );
    if (result.matched && result.auth != null) {
      await TokenStorage.instance.saveToken(result.auth!.token);
      state = AuthLoggedIn(result.auth!.user);
      await AppWsClient.instance.connect();
    }
    return result;
  }

  /// H9 - sua ten/avatar.
  Future<void> updateProfile(String name, String? avatarUrl) async {
    final user = await unwrapApi(
      () => ApiClient.instance.dio.put(
        '/api/users/me',
        data: {'name': name, 'avatarUrl': avatarUrl},
      ),
      (data) => AppUser.fromJson(data as Map<String, dynamic>),
    );
    state = AuthLoggedIn(user);
  }

  /// yeu cau 1 (2026-07-15) - tai lai /api/users/me, dung sau khi xac thuc
  /// chu nha xong de cap nhat ownerVerified trong state ngay lap tuc (khong
  /// bat nguoi dung phai dang xuat/dang nhap lai moi thay doi co hieu luc).
  Future<void> refreshMe() async {
    final user = await unwrapApi(
      () => ApiClient.instance.dio.get('/api/users/me'),
      (data) => AppUser.fromJson(data as Map<String, dynamic>),
    );
    state = AuthLoggedIn(user);
  }

  /// H8 - dang xuat, quay ve H7.
  Future<void> logout() async {
    AppWsClient.instance.disconnect();
    await TokenStorage.instance.clear();
    state = const AuthLoggedOut();
  }

  AppUser? get currentUserOrNull =>
      state is AuthLoggedIn ? (state as AuthLoggedIn).user : null;
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(),
);
