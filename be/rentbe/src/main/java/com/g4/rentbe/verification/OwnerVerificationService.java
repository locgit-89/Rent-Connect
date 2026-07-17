package com.g4.rentbe.verification;

import com.g4.rentbe.common.TextNormalizer;
import com.g4.rentbe.common.enums.OwnerVerificationStatus;
import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.common.storage.FileStorageService;
import com.g4.rentbe.user.User;
import com.g4.rentbe.user.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.time.Instant;
import java.util.List;
import java.util.stream.Collectors;

/**
 * yeu cau 1 - dieu phoi quy trinh xac thuc chu nha lan dau: luu ho so ->
 * goi EKYCService (mock) -> goi BankVerificationService (mock) -> tong hop
 * VERIFIED/REJECTED. Xem so do "KIEN TRUC HE THONG" trong CLAUDE.md goc.
 */
@Service
@RequiredArgsConstructor
public class OwnerVerificationService {

    private final OwnerVerificationRepository ownerVerificationRepository;
    private final UserRepository userRepository;
    private final FileStorageService fileStorageService;
    private final EkycService ekycService;
    private final BankVerificationService bankVerificationService;

    /**
     * Sua 2026-07-16 - bo tham so portrait + kiem tra so khop khuon mat (xem
     * ghi chu day du trong EkycService). termsAccepted thay the vai tro do:
     * chu nha phai doc va dong y "Dieu khoan hop dong" o FE
     * (contract_terms_screen.dart) truoc khi goi duoc API nay - kiem tra lai
     * o day de khong chi tin FE.
     */
    @Transactional
    public OwnerVerificationResponse submit(User user, String fullName, String citizenId, String citizenAddress,
                                             String bankAccountNumber, boolean termsAccepted,
                                             MultipartFile idFront, MultipartFile idBack) {
        if (idFront == null || idFront.isEmpty() || idBack == null || idBack.isEmpty()) {
            throw ApiException.badRequest("Vui lòng chọn đủ 2 ảnh: CCCD mặt trước và mặt sau");
        }
        if (fullName == null || fullName.isBlank() || citizenId == null || citizenId.isBlank()
                || citizenAddress == null || citizenAddress.isBlank()
                || bankAccountNumber == null || bankAccountNumber.isBlank()) {
            throw ApiException.badRequest("Vui lòng điền đầy đủ thông tin");
        }
        if (!termsAccepted) {
            throw ApiException.badRequest("Vui lòng đọc và đồng ý điều khoản hợp đồng trước khi gửi");
        }

        // BUOC 2 - luu ho so, trang thai PENDING (upsert - tai su dung 1 dong/user
        // kem gui lai ho so sau REJECTED, xem ghi chu trong dulieu.sql).
        OwnerVerification v = ownerVerificationRepository.findByUserId(user.getId())
                .orElse(OwnerVerification.builder().user(user).build());
        v.setFullName(fullName.trim());
        v.setCitizenId(citizenId.trim());
        v.setCitizenAddress(citizenAddress.trim());
        v.setBankAccountNumber(bankAccountNumber.trim());
        v.setIdFrontUrl(fileStorageService.store(idFront, "verification"));
        v.setIdBackUrl(fileStorageService.store(idBack, "verification"));
        v.setStatus(OwnerVerificationStatus.PENDING);

        // BUOC 3+4 - goi EKYCService (mock, dung Claude vision that de OCR).
        EkycService.EkycResult ekyc = ekycService.verify(idFront, idBack);
        v.setDocumentValid(ekyc.success() && ekyc.documentValid());
        v.setOcrName(ekyc.ocrName());
        v.setOcrCitizenId(ekyc.ocrCitizenId());
        v.setOcrAddress(ekyc.ocrAddress());

        // BUOC 5 - goi BankVerificationService (mock, so khop mock_bank_accounts).
        boolean bankMatched = bankVerificationService.verify(fullName, bankAccountNumber);
        v.setBankMatched(bankMatched);

        // BUOC 6 - tong hop ket qua.
        List<String> failReasons = new java.util.ArrayList<>();
        if (!ekyc.success()) {
            failReasons.add("Không thể kết nối dịch vụ eKYC, vui lòng thử lại sau");
        } else {
            if (!ekyc.documentValid()) {
                failReasons.add("Ảnh CCCD mặt trước không hợp lệ hoặc không rõ nét");
            }
            if (!TextNormalizer.looseEquals(ekyc.ocrName(), fullName)) {
                failReasons.add("Họ tên nhập vào không khớp với CCCD (OCR đọc được: \""
                        + (ekyc.ocrName().isBlank() ? "không đọc được" : ekyc.ocrName()) + "\")");
            }
            if (!TextNormalizer.looseEquals(ekyc.ocrCitizenId(), citizenId)) {
                failReasons.add("Số CCCD nhập vào không khớp với ảnh (OCR đọc được: \""
                        + (ekyc.ocrCitizenId().isBlank() ? "không đọc được" : ekyc.ocrCitizenId()) + "\")");
            }
        }
        if (!bankMatched) {
            failReasons.add("Số tài khoản ngân hàng không khớp với chủ tài khoản đã đăng ký");
        }

        boolean verified = failReasons.isEmpty();
        v.setStatus(verified ? OwnerVerificationStatus.VERIFIED : OwnerVerificationStatus.REJECTED);
        v.setRejectReason(verified ? null : String.join("; ", failReasons));
        v.setReviewedAt(Instant.now());
        v = ownerVerificationRepository.save(v);

        user.setOwnerVerified(verified);
        userRepository.save(user);

        return OwnerVerificationResponse.from(v);
    }

    @Transactional(readOnly = true)
    public OwnerVerificationResponse myStatus(Long userId) {
        return ownerVerificationRepository.findByUserId(userId)
                .map(OwnerVerificationResponse::from)
                .orElse(null);
    }

    @Transactional(readOnly = true)
    public List<OwnerVerificationResponse> adminList(OwnerVerificationStatus status) {
        List<OwnerVerification> all = status == null
                ? ownerVerificationRepository.findAllWithUser()
                : ownerVerificationRepository.findAllByStatusWithUser(status);
        return all.stream().map(OwnerVerificationResponse::from).collect(Collectors.toList());
    }
}
