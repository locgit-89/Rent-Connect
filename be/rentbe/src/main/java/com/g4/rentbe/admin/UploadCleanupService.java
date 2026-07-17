package com.g4.rentbe.admin;

import com.g4.rentbe.billing.UtilityBillRepository;
import com.g4.rentbe.common.storage.FileStorageService;
import com.g4.rentbe.report.RoomAppealRepository;
import com.g4.rentbe.room.RoomRepository;
import com.g4.rentbe.user.UserRepository;
import com.g4.rentbe.verification.OwnerVerificationRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.HashSet;
import java.util.Set;

/**
 * Don rac thu muc uploads/: theo thoi gian, file anh tich tu nhieu nguon (tai
 * khoan bi xoa nhung anh avatar/CCCD cu chua xoa theo, anh preview cua
 * IdCardScanService khong bao gio duoc luu vao DB, anh phong cu sau khi chu
 * nha thay anh moi...) khong con duoc bat ky dong du lieu nao tham chieu nua
 * nhung van nam tren dia. Service nay quet toan bo DB de biet duong dan nao
 * THUC SU dang duoc dung, roi xoa moi file khac trong uploads/ - chi dong
 * den file tren dia, khong dong gi den du lieu trong DB.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class UploadCleanupService {

    private final UserRepository userRepository;
    private final RoomRepository roomRepository;
    private final OwnerVerificationRepository ownerVerificationRepository;
    private final UtilityBillRepository utilityBillRepository;
    private final RoomAppealRepository roomAppealRepository;
    private final FileStorageService fileStorageService;

    /** Chay tu dong moi ngay luc 3h sang - don don cac file mo coi phat sinh trong ngay. */
    @Scheduled(cron = "0 0 3 * * *")
    public void scheduledCleanup() {
        int deleted = cleanup();
        if (deleted > 0) {
            log.info("Don rac uploads/ tu dong: da xoa {} file mo coi", deleted);
        }
    }

    @Transactional(readOnly = true)
    public int cleanup() {
        Set<String> referenced = new HashSet<>();

        userRepository.findAll().forEach(u -> addIfPresent(referenced, u.getAvatarUrl()));

        roomRepository.findAll().forEach(r -> {
            r.getImages().forEach(img -> addIfPresent(referenced, img.getUrl()));
            String snapshot = r.getHiddenSnapshotImages();
            if (snapshot != null && !snapshot.isBlank()) {
                for (String url : snapshot.split(",")) {
                    addIfPresent(referenced, url);
                }
            }
        });

        ownerVerificationRepository.findAll().forEach(v -> {
            addIfPresent(referenced, v.getIdFrontUrl());
            addIfPresent(referenced, v.getIdBackUrl());
        });

        utilityBillRepository.findAll().forEach(b -> addIfPresent(referenced, b.getReceiptImageUrl()));

        roomAppealRepository.findAll().forEach(a -> addIfPresent(referenced, a.getImageUrl()));

        return fileStorageService.deleteUnreferenced(referenced);
    }

    private void addIfPresent(Set<String> set, String url) {
        if (url != null && !url.isBlank()) {
            set.add(url);
        }
    }
}
