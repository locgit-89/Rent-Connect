package com.g4.rentbe.auth;

import com.g4.rentbe.common.dto.ApiResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {

    private final AuthService authService;

    @PostMapping("/register")
    public ApiResponse<OtpChallengeResponse> register(@Valid @RequestBody RegisterRequest request) {
        return ApiResponse.ok(authService.register(request));
    }

    @PostMapping("/login")
    public ApiResponse<OtpChallengeResponse> login(@Valid @RequestBody LoginRequest request) {
        return ApiResponse.ok(authService.login(request));
    }

    @PostMapping("/resend-otp")
    public ApiResponse<OtpChallengeResponse> resendOtp(@Valid @RequestBody ResendOtpRequest request) {
        return ApiResponse.ok(authService.resendOtp(request));
    }

    @PostMapping("/verify-otp")
    public ApiResponse<OtpVerifyResult> verifyOtp(@Valid @RequestBody VerifyOtpRequest request) {
        return ApiResponse.ok(authService.verifyOtp(request));
    }
}
