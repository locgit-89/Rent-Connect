package com.g4.rentbe.verification;

import com.g4.rentbe.common.enums.OwnerVerificationStatus;

import java.time.Instant;

public record OwnerVerificationResponse(
        Long id, Long userId, String userName, String userPhone,
        String fullName, String citizenId, String citizenAddress, String bankAccountNumber,
        String idFrontUrl, String idBackUrl,
        OwnerVerificationStatus status,
        Boolean documentValid, String ocrName, String ocrCitizenId, String ocrAddress,
        Boolean bankMatched, String rejectReason,
        Instant reviewedAt, Instant createdAt
) {
    public static OwnerVerificationResponse from(OwnerVerification v) {
        return new OwnerVerificationResponse(
                v.getId(), v.getUser().getId(), v.getUser().getName(), v.getUser().getPhone(),
                v.getFullName(), v.getCitizenId(), v.getCitizenAddress(), v.getBankAccountNumber(),
                v.getIdFrontUrl(), v.getIdBackUrl(),
                v.getStatus(),
                v.getDocumentValid(), v.getOcrName(), v.getOcrCitizenId(), v.getOcrAddress(),
                v.getBankMatched(), v.getRejectReason(),
                v.getReviewedAt(), v.getCreatedAt()
        );
    }
}
