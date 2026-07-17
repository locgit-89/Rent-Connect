package com.g4.rentbe.billing;

import java.math.BigDecimal;

public record OwnerSettingsResponse(Long ownerId, BigDecimal electricityPrice, BigDecimal waterPrice, short billingDay) {

    public static OwnerSettingsResponse from(OwnerSettings s) {
        return new OwnerSettingsResponse(s.getOwner().getId(), s.getElectricityPrice(), s.getWaterPrice(), s.getBillingDay());
    }
}
