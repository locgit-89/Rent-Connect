package com.g4.rentbe.contract;

import com.g4.rentbe.common.enums.ContractActionType;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;

public record ContractTempResponse(
        Long id, Long roomId, String roomTitle, String roomAddress, Long ownerId, Long tenantId,
        String tenantName, String tenantPhone, BigDecimal price, BigDecimal deposit, String note,
        BigDecimal electricityPrice, BigDecimal waterPrice,
        BigDecimal lastElectricityReading, BigDecimal lastWaterReading,
        LocalDate moveInDate, Short durationMonths,
        ContractActionType actionType, Long targetContractId, boolean updating, Instant createdAt
) {
    public static ContractTempResponse from(ContractTemp t) {
        return new ContractTempResponse(t.getId(), t.getRoom().getId(), t.getRoom().getTitle(),
                t.getRoom().getAddress().getAddress(),
                t.getOwner().getId(), t.getTenant() != null ? t.getTenant().getId() : null,
                t.getTenantName(), t.getTenantPhone(), t.getPrice(), t.getDeposit(), t.getNote(),
                t.getElectricityPrice(), t.getWaterPrice(),
                t.getLastElectricityReading(), t.getLastWaterReading(),
                t.getMoveInDate(), t.getDurationMonths(),
                t.getActionType(), t.getTargetContract() != null ? t.getTargetContract().getId() : null,
                t.isUpdating(), t.getCreatedAt());
    }
}
