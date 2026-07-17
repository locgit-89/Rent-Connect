package com.g4.rentbe.map;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.room.RoomFilterRequest;
import com.g4.rentbe.room.RoomResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.util.List;

/** H1/H10 (marker ban do) + H1G (danh sach phong 1 dia chi). Khong can dang nhap. */
@RestController
@RequestMapping("/api/map")
@RequiredArgsConstructor
public class MapController {

    private final MapService mapService;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping("/markers")
    public ApiResponse<List<MapMarkerResponse>> markers(@RequestParam(required = false) Double lat,
                                                          @RequestParam(required = false) Double lng,
                                                          @RequestParam(required = false) Double radiusKm,
                                                          @RequestParam(required = false) BigDecimal minPrice,
                                                          @RequestParam(required = false) BigDecimal maxPrice,
                                                          @RequestParam(required = false) Boolean wifi,
                                                          @RequestParam(required = false) Boolean kitchen,
                                                          @RequestParam(required = false) Boolean balcony) {
        RoomFilterRequest filter = new RoomFilterRequest(lat, lng, radiusKm, minPrice, maxPrice, wifi, kitchen, balcony);
        return ApiResponse.ok(mapService.markers(filter, currentUserProvider.getUserIdOrNull()));
    }

    @GetMapping("/addresses/{addressId}/rooms")
    public ApiResponse<List<RoomResponse>> roomsAtAddress(@PathVariable Long addressId) {
        return ApiResponse.ok(mapService.roomsAtAddress(addressId, currentUserProvider.getUserIdOrNull()));
    }
}
