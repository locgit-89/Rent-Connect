package com.g4.rentbe.billing;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

import java.math.BigDecimal;

/**
 * H40 - thong tin ky thuat: gia dien/nuoc, ngay tinh tien.
 * Loi 1 (2026-07-16) - don gia dien/nuoc phai lon hon 0 (khong am, khong bang 0).
 */
public record OwnerSettingsRequest(
        @NotNull @Positive(message = "Giá điện phải lớn hơn 0") BigDecimal electricityPrice,
        @NotNull @Positive(message = "Giá nước phải lớn hơn 0") BigDecimal waterPrice,
        @NotNull @Min(1) @Max(28) Short billingDay
) {
}
