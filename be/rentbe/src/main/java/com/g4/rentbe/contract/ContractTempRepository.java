package com.g4.rentbe.contract;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface ContractTempRepository extends JpaRepository<ContractTemp, Long> {

    Optional<ContractTemp> findByRoomId(Long roomId);

    List<ContractTemp> findByOwnerId(Long ownerId);

    // yeu cau 5 (2026-07-15) - de MapService biet phong PENDING_CONFIRMATION
    // nao khach dang cho xac nhan can hien (mau den) tren ban do cua khach do.
    List<ContractTemp> findByTenantId(Long tenantId);
}
