package com.g4.rentbe.admin;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.verification.IdPhotoRedactionService;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Cac thao tac bao tri thu cong cho admin - khong lien quan nghiep vu thue
 * phong, chi phuc vu don dep/chuan bi truoc khi chia se du an. Nam duoi
 * /api/admin/** nen da duoc SecurityConfig gioi han chi ADMIN goi duoc.
 */
@RestController
@RequestMapping("/api/admin/maintenance")
@RequiredArgsConstructor
public class MaintenanceController {

    private final UploadCleanupService uploadCleanupService;
    private final IdPhotoRedactionService idPhotoRedactionService;

    /** Xoa moi file trong uploads/ khong con duoc bat ky du lieu nao tham chieu. */
    @PostMapping("/cleanup-uploads")
    public ApiResponse<String> cleanupUploads() {
        int deleted = uploadCleanupService.cleanup();
        return ApiResponse.ok("Đã xóa " + deleted + " file không sử dụng", null);
    }

    /**
     * Ghi de MOI anh CCCD that (mat truoc/sau, moi ho so xac thuc) bang anh
     * che - dung truoc khi nop/chia se du an. Khong the hoan tac (chi xac
     * thuc lai tu dau moi co anh that tro lai) - tai khoan van giu nguyen
     * trang thai da xac thuc, khong bi anh huong.
     */
    @PostMapping("/redact-id-photos")
    public ApiResponse<String> redactIdPhotos() {
        int redacted = idPhotoRedactionService.redactAll();
        return ApiResponse.ok("Đã ẩn " + redacted + " ảnh CCCD", null);
    }
}
