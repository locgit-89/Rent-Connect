package com.g4.rentbe.verification;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.common.enums.OwnerVerificationStatus;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/** yeu cau 1 - trang quan ly ho so xac thuc chu nha (Admin web): danh sach + loc theo trang thai. */
@RestController
@RequestMapping("/api/admin/owner-verifications")
@RequiredArgsConstructor
public class OwnerVerificationAdminController {

    private final OwnerVerificationService ownerVerificationService;

    @GetMapping
    public ApiResponse<List<OwnerVerificationResponse>> list(@RequestParam(required = false) OwnerVerificationStatus status) {
        return ApiResponse.ok(ownerVerificationService.adminList(status));
    }
}
