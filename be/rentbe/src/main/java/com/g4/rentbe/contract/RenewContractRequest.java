package com.g4.rentbe.contract;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.PositiveOrZero;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * Yeu cau 6 - H37 "Gia han hop dong" (thu cong, thay the co che tu dong cu).
 * Nguoi thue giu nguyen tu hop dong cu, chi cac gia tri nay duoc phep sua.
 * Loi 1 (2026-07-16) - moi truong so tien/chi so deu phai khong am.
 */
public record RenewContractRequest(
        @NotNull @Positive(message = "Giá phải lớn hơn 0") BigDecimal price,
        @PositiveOrZero(message = "Tiền cọc phải là số không âm") BigDecimal deposit,
        String note,
        @PositiveOrZero(message = "Giá điện phải là số không âm") BigDecimal electricityPrice,
        @PositiveOrZero(message = "Giá nước phải là số không âm") BigDecimal waterPrice,
        @PositiveOrZero(message = "Chỉ số điện phải là số không âm") BigDecimal electricityReading,
        @PositiveOrZero(message = "Chỉ số nước phải là số không âm") BigDecimal waterReading,
        @NotNull(message = "Ngày vào ở không được để trống") LocalDate moveInDate,
        @NotNull(message = "Số tháng thuê không được để trống") @Positive(message = "Số tháng thuê phải lớn hơn 0") Short durationMonths
) {
}
