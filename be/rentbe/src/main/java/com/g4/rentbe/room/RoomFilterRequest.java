package com.g4.rentbe.room;

import java.math.BigDecimal;

/** H12 - loc theo gia (0-10 trieu), khoang cach (0-10km) va tien ich. Cac field null = khong loc theo tieu chi do. */
public record RoomFilterRequest(
        Double centerLat,
        Double centerLng,
        Double radiusKm,
        BigDecimal minPrice,
        BigDecimal maxPrice,
        Boolean wifi,
        Boolean kitchen,
        Boolean balcony
) {

    /**
     * Loc theo gia/tien ich (khong ke ban kinh) - dung chung cho
     * RoomService.search (danh sach phong phang) va MapService.markers
     * (nhom theo dia chi), tranh trung lap logic o 2 noi.
     */
    public boolean matchesPriceAndAmenities(Room room) {
        if (minPrice != null && room.getPrice().compareTo(minPrice) < 0) return false;
        if (maxPrice != null && room.getPrice().compareTo(maxPrice) > 0) return false;
        if (Boolean.TRUE.equals(wifi) && !room.isHasWifi()) return false;
        if (Boolean.TRUE.equals(kitchen) && !room.isHasKitchen()) return false;
        if (Boolean.TRUE.equals(balcony) && !room.isHasBalcony()) return false;
        return true;
    }
}
