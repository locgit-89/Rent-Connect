package com.g4.rentbe.contract;

import com.g4.rentbe.common.enums.ContractStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.List;
import java.util.Optional;

public interface ContractRepository extends JpaRepository<Contract, Long> {

    List<Contract> findByOwnerIdAndStatus(Long ownerId, ContractStatus status);

    List<Contract> findByTenantIdAndStatus(Long tenantId, ContractStatus status);

    List<Contract> findByTenantId(Long tenantId);

    List<Contract> findByStatus(ContractStatus status);

    Optional<Contract> findByRoomIdAndStatus(Long roomId, ContractStatus status);

    boolean existsByRoomIdAndTenantId(Long roomId, Long tenantId);

    /** Yeu cau 7 - ung vien cho ContractRenewalScheduler quet moi ngay (hop dong co han, dang hieu luc). */
    List<Contract> findByStatusAndDurationMonthsIsNotNull(ContractStatus status);

    long countByStatus(ContractStatus status);

    /** A2 (Dashboard Admin) - so nguoi dung da tung la khach thue (co it nhat 1 hop dong). */
    @Query("select count(distinct c.tenant.id) from Contract c")
    long countDistinctTenants();
}
