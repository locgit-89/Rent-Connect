package com.g4.rentbe.auth;

/** otpCode duoc tra thang ve cho FE hien thi (mock OTP - xem H5), khong gui SMS that. */
public record OtpChallengeResponse(String pendingToken, String otpCode, long expiresInSeconds) {
}
