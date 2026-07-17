package com.g4.rentbe.billing;

import java.math.BigDecimal;
import java.time.Instant;

public record UtilityBillResponse(
        Long id, Long contractId, short month, short year,
        BigDecimal electricityOld, BigDecimal electricityNew, BigDecimal waterOld, BigDecimal waterNew,
        BigDecimal rentPrice, BigDecimal electricityPrice, BigDecimal waterPrice,
        BigDecimal totalAmount, boolean sent, Instant sentAt, String receiptImageUrl
) {
    public static UtilityBillResponse from(UtilityBill b) {
        return new UtilityBillResponse(b.getId(), b.getContract().getId(), b.getMonth(), b.getYear(),
                b.getElectricityOld(), b.getElectricityNew(), b.getWaterOld(), b.getWaterNew(),
                b.getRentPrice(), b.getElectricityPrice(), b.getWaterPrice(), b.getTotalAmount(),
                b.getSentAt() != null, b.getSentAt(), b.getReceiptImageUrl());
    }
}
