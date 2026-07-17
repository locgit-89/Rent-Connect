package com.g4.rentbe.address;

import jakarta.validation.constraints.NotBlank;

/**
 * H28B - chu nha them 1 dia chi moi. Khong nhan lat/lng tu client - luon
 * geocode lai server-side qua Nominatim de dam bao icon tren ban do dung
 * toa do (xem AddressService.create), giong nguyen tac da ap dung cho phong
 * o H28.
 */
public record AddressRequest(
        @NotBlank(message = "Tên đại diện không được để trống") String label,
        @NotBlank(message = "Địa chỉ không được để trống") String address
) {
}
