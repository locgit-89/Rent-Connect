package com.g4.rentbe.favorite;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.room.RoomResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/** H15/H23 - danh sach yeu thich. */
@RestController
@RequestMapping("/api/favorites")
@RequiredArgsConstructor
public class FavoriteController {

    private final FavoriteService favoriteService;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping
    public ApiResponse<List<RoomResponse>> list() {
        return ApiResponse.ok(favoriteService.list(currentUserProvider.getUserId()));
    }

    @PostMapping("/{roomId}")
    public ApiResponse<Void> add(@PathVariable Long roomId) {
        favoriteService.add(currentUserProvider.getUserId(), roomId);
        return ApiResponse.ok("Đã thêm vào yêu thích", null);
    }

    @DeleteMapping("/{roomId}")
    public ApiResponse<Void> remove(@PathVariable Long roomId) {
        favoriteService.remove(currentUserProvider.getUserId(), roomId);
        return ApiResponse.ok("Đã bỏ yêu thích", null);
    }
}
