package com.g4.rentbe.billing;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface UtilityBillRepository extends JpaRepository<UtilityBill, Long> {

    Optional<UtilityBill> findByContractIdAndMonthAndYear(Long contractId, short month, short year);

    List<UtilityBill> findByContractIdOrderByYearDescMonthDesc(Long contractId);

    /** Yeu cau 7 - "hoa don dau tien" cua hop dong la khi khong con dong nao
     * khac thang/nam dang tinh (loai tru chinh dong dang sua neu tinh lai). */
    boolean existsByContractIdAndMonthAndYearNot(Long contractId, short month, short year);
}
