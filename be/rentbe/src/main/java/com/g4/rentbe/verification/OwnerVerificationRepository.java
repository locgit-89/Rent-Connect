package com.g4.rentbe.verification;

import com.g4.rentbe.common.enums.OwnerVerificationStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.List;
import java.util.Optional;

public interface OwnerVerificationRepository extends JpaRepository<OwnerVerification, Long> {

    @Query("SELECT v FROM OwnerVerification v JOIN FETCH v.user WHERE v.user.id = :userId")
    Optional<OwnerVerification> findByUserId(Long userId);

    @Query("SELECT v FROM OwnerVerification v JOIN FETCH v.user ORDER BY v.createdAt DESC")
    List<OwnerVerification> findAllWithUser();

    @Query("SELECT v FROM OwnerVerification v JOIN FETCH v.user WHERE v.status = :status ORDER BY v.createdAt DESC")
    List<OwnerVerification> findAllByStatusWithUser(OwnerVerificationStatus status);
}
