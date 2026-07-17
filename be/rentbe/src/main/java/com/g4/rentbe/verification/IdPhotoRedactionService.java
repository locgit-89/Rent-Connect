package com.g4.rentbe.verification;

import com.g4.rentbe.common.storage.FileStorageService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.IOException;

/**
 * Cong cu bao tri thu cong (KHONG tu dong chay, chi goi khi admin chu dong
 * bam - vd truoc khi nop/chia se du an) - ghi de anh CCCD that (mat truoc/
 * sau) cua MOI ho so xac thuc bang 1 anh che, giu nguyen duong dan file nen
 * cot DB (id_front_url/id_back_url) va trang thai da xac thuc cua tai khoan
 * KHONG bi anh huong - chi noi dung anh that bi xoa. Khong duoc dat @Scheduled:
 * neu chay tu dong se pha luon tinh nang OCR/eKYC that dang dung de phat trien.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class IdPhotoRedactionService {

    private static final String LABEL = "ID PHOTO REMOVED";

    private final OwnerVerificationRepository ownerVerificationRepository;
    private final FileStorageService fileStorageService;

    @Transactional(readOnly = true)
    public int redactAll() {
        int count = 0;
        for (OwnerVerification v : ownerVerificationRepository.findAll()) {
            count += redact(v.getIdFrontUrl());
            count += redact(v.getIdBackUrl());
        }
        return count;
    }

    private int redact(String relativeUrl) {
        if (relativeUrl == null || relativeUrl.isBlank()) return 0;
        try {
            fileStorageService.overwriteWithPlaceholder(relativeUrl, LABEL);
            return 1;
        } catch (IOException e) {
            log.warn("Không ẩn được ảnh CCCD {}: {}", relativeUrl, e.getMessage());
            return 0;
        }
    }
}
