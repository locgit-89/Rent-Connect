package com.g4.rentbe.room;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

import java.math.BigDecimal;
import java.util.List;

/**
 * H28 (them phong) / H29 (sua phong). imageUrls la danh sach url da upload
 * qua /api/uploads. Dia chi chon tu danh sach da luu (H28B), khong nhap tay
 * nua (yeu cau 1+2, 2026-07-12) - chi con addressId.
 */
public record RoomRequest(
        @NotBlank(message = "Tên phòng không được để trống") String title,
        String description,
        @Positive(message = "Diện tích phải lớn hơn 0") Double area,
        @NotNull(message = "Vui lòng chọn địa chỉ") Long addressId,
        @NotNull(message = "Giá phòng không được để trống") @Positive(message = "Giá phòng phải lớn hơn 0") BigDecimal price,
        boolean hasWifi,
        boolean hasKitchen,
        boolean hasBalcony,
        List<String> imageUrls
) {
}
