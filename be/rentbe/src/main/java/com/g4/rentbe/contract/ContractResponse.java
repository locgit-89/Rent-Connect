package com.g4.rentbe.contract;

import com.g4.rentbe.common.enums.ContractStatus;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;

public record ContractResponse(
        Long id, Long roomId, String roomTitle, String roomAddress, Long ownerId, String ownerName,
        Long tenantId, String tenantName, String tenantPhone, BigDecimal price, BigDecimal deposit, String note,
        BigDecimal electricityPrice, BigDecimal waterPrice,
        BigDecimal lastElectricityReading, BigDecimal lastWaterReading,
        LocalDate moveInDate, Short durationMonths,
        LocalDate endDate, ContractStatus status, Instant startedAt, Instant endedAt
) {
    public static ContractResponse from(Contract c) {
        // Yeu cau 6 - endDate tinh san o backend (moveInDate + durationMonths)
        // de FE khong phai tu lam toan thang, dung de biet khi nao duoc phep
        // "Gia han hop dong" (H37).
        LocalDate endDate = c.getDurationMonths() != null
                ? c.getMoveInDate().plusMonths(c.getDurationMonths())
                : null;
        return new ContractResponse(c.getId(), c.getRoom().getId(), c.getRoom().getTitle(),
                c.getRoom().getAddress().getAddress(),
                c.getOwner().getId(), c.getOwner().getName(), c.getTenant().getId(), c.getTenant().getName(),
                c.getTenant().getPhone(),
                c.getPrice(), c.getDeposit(), c.getNote(),
                c.getElectricityPrice(), c.getWaterPrice(),
                c.getLastElectricityReading(), c.getLastWaterReading(),
                c.getMoveInDate(), c.getDurationMonths(),
                endDate, c.getStatus(), c.getStartedAt(), c.getEndedAt());
    }
}
