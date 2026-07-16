package com.g4.rentbe.auth;

import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.security.JwtService;
import com.g4.rentbe.user.User;
import com.g4.rentbe.user.UserRepository;
import com.g4.rentbe.user.UserResponse;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.security.SecureRandom;
import java.time.Instant;

/**
 * H4-H7: dang ky / dang nhap / xac thuc OTP (mock, khong gui SMS that - xem
 * be/rentbe/CLAUDE.md). OTP luon gan voi 1 user cu the qua pendingToken de
 * tranh user A xem duoc OTP cua user B.
 */
@Service
public class AuthService {

    private static final SecureRandom RANDOM = new SecureRandom();

    private final UserRepository userRepository;
    private final OtpCodeRepository otpCodeRepository;
    private final JwtService jwtService;
    private final long otpExpirationMinutes;
    private final int otpMaxAttempts;
    private final long pendingTokenExpirationMs;

    public AuthService(UserRepository userRepository,
                        OtpCodeRepository otpCodeRepository,
                        JwtService jwtService,
                        @Value("${app.otp.expiration-minutes}") long otpExpirationMinutes,
                        @Value("${app.otp.max-attempts}") int otpMaxAttempts,
                        @Value("${app.auth.pending-token-expiration-ms}") long pendingTokenExpirationMs) {
        this.userRepository = userRepository;
        this.otpCodeRepository = otpCodeRepository;
        this.jwtService = jwtService;
        this.otpExpirationMinutes = otpExpirationMinutes;
        this.otpMaxAttempts = otpMaxAttempts;
        this.pendingTokenExpirationMs = pendingTokenExpirationMs;
    }

    public OtpChallengeResponse register(RegisterRequest request) {
        if (userRepository.existsByPhone(request.phone())) {
            throw ApiException.conflict("Số điện thoại này đã được đăng ký, vui lòng đăng nhập");
        }
        User user = userRepository.save(User.builder()
                .name(request.name())
                .phone(request.phone())
                .build());
        return issueOtpChallenge(user);
    }

    public OtpChallengeResponse login(LoginRequest request) {
        User user = userRepository.findByPhone(request.phone())
                .orElseThrow(() -> ApiException.notFound("Số điện thoại chưa được đăng ký, vui lòng đăng ký trước"));
        requireNotLocked(user);
        return issueOtpChallenge(user);
    }

    public OtpChallengeResponse resendOtp(ResendOtpRequest request) {
        Long userId = jwtService.parsePendingToken(request.pendingToken());
        User user = userRepository.findById(userId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy user"));
        return issueOtpChallenge(user, request.pendingToken());
    }

    public OtpVerifyResult verifyOtp(VerifyOtpRequest request) {
        Long userId = jwtService.parsePendingToken(request.pendingToken());
        if (request.code() == null || request.code().isBlank()) {
            throw ApiException.badRequest("Hãy nhập OTP");
        }

        OtpCode otp = otpCodeRepository.findTopByUserIdOrderByCreatedAtDesc(userId)
                .orElseThrow(() -> ApiException.unauthorized("Không tìm thấy mã OTP, vui lòng thử lại"));

        if (otp.isVerified()) {
            throw ApiException.badRequest("Mã OTP này đã được sử dụng");
        }
        if (Instant.now().isAfter(otp.getExpiresAt())) {
            throw ApiException.badRequest("Mã OTP đã hết hạn, vui lòng bấm Gửi lại mã OTP");
        }

        if (otp.getCode().equals(request.code())) {
            User user = userRepository.findById(userId).orElseThrow(() -> ApiException.notFound("Không tìm thấy user"));
            requireNotLocked(user);
            otp.setVerified(true);
            otpCodeRepository.save(otp);
            String accessToken = jwtService.generateAccessToken(userId);
            AuthResponse auth = new AuthResponse(accessToken, UserResponse.from(user));
            return new OtpVerifyResult(true, otp.getAttempts(), otpMaxAttempts, false, auth);
        }

        otp.setAttempts(otp.getAttempts() + 1);
        otpCodeRepository.save(otp);
        boolean maxReached = otp.getAttempts() >= otpMaxAttempts;
        return new OtpVerifyResult(false, otp.getAttempts(), otpMaxAttempts, maxReached, null);
    }

    /** A3 (trang Admin web) - tài khoản bị admin khóa thì không được đăng nhập/xác thực OTP nữa. */
    private void requireNotLocked(User user) {
        if (user.isLocked()) {
            throw ApiException.forbidden("Tài khoản này đã bị khóa, vui lòng liên hệ quản trị viên");
        }
    }

    private OtpChallengeResponse issueOtpChallenge(User user) {
        String pendingToken = jwtService.generatePendingToken(user.getId(), pendingTokenExpirationMs);
        return issueOtpChallenge(user, pendingToken);
    }

    private OtpChallengeResponse issueOtpChallenge(User user, String pendingToken) {
        String code = String.format("%06d", RANDOM.nextInt(1_000_000));
        Instant expiresAt = Instant.now().plusSeconds(otpExpirationMinutes * 60);
        otpCodeRepository.save(OtpCode.builder()
                .user(user)
                .code(code)
                .expiresAt(expiresAt)
                .build());
        return new OtpChallengeResponse(pendingToken, code, otpExpirationMinutes * 60);
    }
}
