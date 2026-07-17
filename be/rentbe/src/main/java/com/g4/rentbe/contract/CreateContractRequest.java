package com.g4.rentbe.contract;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.PositiveOrZero;

import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * H33 - chu nha dien thong tin khach thue khi bat nut "Da cho thue".
 * electricityPrice/waterPrice (yeu cau 7, 2026-07-12): null = dung gia mac
 * dinh cua chu nha o H40. durationMonths null = thue vo thoi han, khong tu
 * dong gia han.
 * Loi 1 (2026-07-16) - moi truong so tien/chi so deu phai khong am (@PositiveOrZero
 * cho phep null, chi chan gia tri am khi co nhap).
 */
public record CreateContractRequest(
        @NotBlank(message = "Tên khách thuê không được để trống") String tenantName,
        @NotBlank(message = "Số điện thoại khách thuê không được để trống") String tenantPhone,
        @NotNull @Positive(message = "Giá phải lớn hơn 0") BigDecimal price,
        @PositiveOrZero(message = "Tiền cọc phải là số không âm") BigDecimal deposit,
        String note,
        @PositiveOrZero(message = "Giá điện phải là số không âm") BigDecimal electricityPrice,
        @PositiveOrZero(message = "Giá nước phải là số không âm") BigDecimal waterPrice,
        // yeu cau 8 (2026-07-15) - so dien/nuoc hien tai cua phong luc bat dau
        // thue, dung lam "so cu" khi gui thong bao tien nha lan dau (yeu cau 7).
        @PositiveOrZero(message = "Chỉ số điện phải là số không âm") BigDecimal electricityReading,
        @PositiveOrZero(message = "Chỉ số nước phải là số không âm") BigDecimal waterReading,
        @NotNull(message = "Ngày vào ở không được để trống") LocalDate moveInDate,
        @Positive(message = "Số tháng thuê phải lớn hơn 0") Short durationMonths
) {
}
