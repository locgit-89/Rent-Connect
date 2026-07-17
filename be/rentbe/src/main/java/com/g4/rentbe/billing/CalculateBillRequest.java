package com.g4.rentbe.billing;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;

import java.math.BigDecimal;

/**
 * H42 - buoc "Tinh": nhap chi so dien/nuoc moi.
 * Loi 1 (2026-07-16) - chi so dien/nuoc phai la so nguyen khong am: @PositiveOrZero
 * chan am o day, con dieu kien "phai la so nguyen" (khong co phan thap phan)
 * duoc kiem tra o UtilityBillService (can logic, khong the dien ta bang
 * annotation don gian).
 */
public record CalculateBillRequest(
        @NotNull @Min(1) @Max(12) Short month,
        @NotNull Short year,
        @NotNull @PositiveOrZero(message = "Chỉ số điện cũ phải là số không âm") BigDecimal electricityOld,
        @NotNull @PositiveOrZero(message = "Chỉ số điện mới phải là số không âm") BigDecimal electricityNew,
        @NotNull @PositiveOrZero(message = "Chỉ số nước cũ phải là số không âm") BigDecimal waterOld,
        @NotNull @PositiveOrZero(message = "Chỉ số nước mới phải là số không âm") BigDecimal waterNew
) {
}
