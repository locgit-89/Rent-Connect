package com.g4.rentbe.verification;

import com.g4.rentbe.common.enums.OwnerVerificationStatus;
import com.g4.rentbe.user.User;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.annotations.UpdateTimestamp;
import org.hibernate.type.SqlTypes;

import java.time.Instant;

/** yeu cau 1 - ho so xac thuc danh tinh chu nha lan dau (mock eKYC). 1 dong/user. */
@Entity
@Table(name = "owner_verifications")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class OwnerVerification {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false, unique = true)
    private User user;

    @Column(name = "full_name", nullable = false, length = 100)
    private String fullName;

    @Column(name = "citizen_id", nullable = false, length = 20)
    private String citizenId;

    @Column(name = "citizen_address", nullable = false, length = 255)
    private String citizenAddress;

    @Column(name = "bank_account_number", nullable = false, length = 30)
    private String bankAccountNumber;

    @Column(name = "id_front_url", nullable = false, columnDefinition = "text")
    private String idFrontUrl;

    @Column(name = "id_back_url", nullable = false, columnDefinition = "text")
    private String idBackUrl;

    @Enumerated(EnumType.STRING)
    @JdbcTypeCode(SqlTypes.NAMED_ENUM)
    @Column(nullable = false, length = 20)
    @Builder.Default
    private OwnerVerificationStatus status = OwnerVerificationStatus.PENDING;

    @Column(name = "document_valid")
    private Boolean documentValid;

    @Column(name = "ocr_name", length = 100)
    private String ocrName;

    @Column(name = "ocr_citizen_id", length = 20)
    private String ocrCitizenId;

    @Column(name = "ocr_address", length = 255)
    private String ocrAddress;

    @Column(name = "bank_matched")
    private Boolean bankMatched;

    @Column(name = "reject_reason", columnDefinition = "text")
    private String rejectReason;

    @Column(name = "reviewed_at")
    private Instant reviewedAt;

    @CreationTimestamp
    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @UpdateTimestamp
    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;
}
