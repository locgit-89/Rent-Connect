package com.g4.rentbe.map;

/**
 * H1/H10 - 1 icon tren ban do = 1 dia chi (yeu cau 1+2, 2026-07-12). Icon
 * khong hien gia trong bat ky truong hop nao (dieu chinh 2026-07-13) - gia
 * phong chi thay duoc sau khi bam icon mo H1G (danh sach phong cua dia chi do).
 */
public record MapMarkerResponse(
        Long addressId,
        String label,
        String address,
        Double latitude,
        Double longitude,
        int roomCount,
        Double distanceKm,
        // yeu cau 5+6 (2026-07-15) - "default" (cong khai, mau mac dinh o FE),
        // "pink" (phong trong cua chinh chu nha dang xem), "yellow" (dang cho
        // thue, chi chu nha/khach dang o thay), "black" (cho khach xac nhan,
        // chi chu nha/khach do thay). Xem MapService.colorFor().
        String color
) {
}
