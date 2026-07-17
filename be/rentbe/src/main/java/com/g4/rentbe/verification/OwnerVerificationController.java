package com.g4.rentbe.verification;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import com.g4.rentbe.user.User;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

/** yeu cau 1 - man hinh xac thuc chu nha lan dau (truoc khi duoc dang phong). */
@RestController
@RequestMapping("/api/owner-verifications")
@RequiredArgsConstructor
public class OwnerVerificationController {

    private final OwnerVerificationService ownerVerificationService;
    private final IdCardScanService idCardScanService;
    private final CurrentUserProvider currentUserProvider;

    /**
     * Nang cap (2026-07-16) - "quet truoc" CCCD ngay khi chu nha vua chon
     * anh, de FE tu dien ho ten/so CCCD/dia chi vao form + hien anh chan
     * dung cat rieng tu CCCD (neu xac dinh duoc). Khong phai buoc xac thuc
     * chinh thuc (xem submit() ben duoi), chi la tro giup nhap lieu.
     */
    @PostMapping(value = "/scan", consumes = "multipart/form-data")
    public ApiResponse<IdCardScanService.ScanResult> scan(
            @RequestParam("idFront") MultipartFile idFront,
            @RequestParam(value = "idBack", required = false) MultipartFile idBack) {
        return ApiResponse.ok(idCardScanService.scan(idFront, idBack));
    }

    @PostMapping(consumes = "multipart/form-data")
    public ApiResponse<OwnerVerificationResponse> submit(@RequestParam String fullName,
                                                           @RequestParam String citizenId,
                                                           @RequestParam String citizenAddress,
                                                           @RequestParam String bankAccountNumber,
                                                           @RequestParam boolean termsAccepted,
                                                           @RequestParam("idFront") MultipartFile idFront,
                                                           @RequestParam("idBack") MultipartFile idBack) {
        User me = currentUserProvider.getUser();
        OwnerVerificationResponse result = ownerVerificationService.submit(
                me, fullName, citizenId, citizenAddress, bankAccountNumber, termsAccepted, idFront, idBack);
        String message = result.status() == com.g4.rentbe.common.enums.OwnerVerificationStatus.VERIFIED
                ? "Xác minh thành công, bạn đã có thể đăng phòng"
                : "Xác minh thất bại: " + result.rejectReason();
        return ApiResponse.ok(message, result);
    }

    @GetMapping("/me")
    public ApiResponse<OwnerVerificationResponse> me() {
        return ApiResponse.ok(ownerVerificationService.myStatus(currentUserProvider.getUserId()));
    }
}
