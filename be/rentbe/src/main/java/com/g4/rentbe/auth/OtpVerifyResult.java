package com.g4.rentbe.auth;

/**
 * matched=false + maxAttemptsReached=true => FE tu dong chuyen sang H7 (dang nhap).
 * matched=false + maxAttemptsReached=false => FE hien thi "Bạn đã nhập sai lần {attempts}" (H6).
 * matched=true => auth chua token + thong tin user, FE chuyen sang H8.
 */
public record OtpVerifyResult(boolean matched, int attempts, int maxAttempts,
                               boolean maxAttemptsReached, AuthResponse auth) {
}
