package com.g4.rentbe.common.storage;

import com.g4.rentbe.billing.UtilityBillPhotoModerationService;
import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.common.exception.ApiException;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/uploads")
@RequiredArgsConstructor
public class FileUploadController {

    private final FileStorageService fileStorageService;
    private final UtilityBillPhotoModerationService utilityBillPhotoModerationService;

    @PostMapping(consumes = "multipart/form-data")
    public ApiResponse<UploadResponse> upload(@RequestParam("file") MultipartFile file,
                                               @RequestParam(defaultValue = "misc") String type) {
        // Loi 2 - anh dinh kem hoa don dien/nuoc phai qua kiem duyet AI truoc
        // khi duoc chap nhan (khong con chap nhan bat ky anh nao nhu truoc).
        if ("bill".equals(type)) {
            UtilityBillPhotoModerationService.ModerationResult result = utilityBillPhotoModerationService.check(file);
            if (!result.passed()) {
                throw ApiException.badRequest(result.message());
            }
        }
        String subDir = switch (type) {
            case "avatar" -> "avatars";
            case "room" -> "rooms";
            case "appeal" -> "appeals";
            case "bill" -> "bills";
            default -> "misc";
        };
        return ApiResponse.ok(new UploadResponse(fileStorageService.store(file, subDir)));
    }

    public record UploadResponse(String url) {
    }
}
