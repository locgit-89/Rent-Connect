package com.g4.rentbe.room;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.report.RoomAppealRequest;
import com.g4.rentbe.report.RoomAppealResponse;
import com.g4.rentbe.report.RoomAppealService;
import com.g4.rentbe.security.CurrentUserProvider;
import com.g4.rentbe.user.User;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.util.List;

@RestController
@RequestMapping("/api/rooms")
@RequiredArgsConstructor
public class RoomController {

    private final RoomService roomService;
    private final RoomAppealService roomAppealService;
    private final CurrentUserProvider currentUserProvider;

    /** H1/H10 (ban do) + H12 (filter). Khong can dang nhap. */
    @GetMapping
    public ApiResponse<List<RoomResponse>> search(@RequestParam(required = false) Double lat,
                                                   @RequestParam(required = false) Double lng,
                                                   @RequestParam(required = false) Double radiusKm,
                                                   @RequestParam(required = false) BigDecimal minPrice,
                                                   @RequestParam(required = false) BigDecimal maxPrice,
                                                   @RequestParam(required = false) Boolean wifi,
                                                   @RequestParam(required = false) Boolean kitchen,
                                                   @RequestParam(required = false) Boolean balcony) {
        RoomFilterRequest filter = new RoomFilterRequest(lat, lng, radiusKm, minPrice, maxPrice, wifi, kitchen, balcony);
        return ApiResponse.ok(roomService.search(filter, currentUserProvider.getUserIdOrNull()));
    }

    /** H11A/H11B - danh sach phong cua chinh chu nha dang dang nhap (khong gom phong dang cho duyet - xem /pending). */
    @GetMapping("/mine")
    public ApiResponse<List<RoomResponse>> mine() {
        User me = currentUserProvider.getUser();
        return ApiResponse.ok(roomService.myRooms(me.getId()));
    }

    /** yeu cau 2 - trang "Phong dang cho duyet" cua chu nha. */
    @GetMapping("/pending")
    public ApiResponse<List<RoomResponse>> pending() {
        User me = currentUserProvider.getUser();
        return ApiResponse.ok(roomService.pendingRooms(me.getId()));
    }

    /** yeu cau 2 - chu nha bam "Xem thong bao", tat badge do. */
    @PostMapping("/{id}/mark-review-read")
    public ApiResponse<Void> markReviewRead(@PathVariable Long id) {
        roomService.markReviewMessageRead(currentUserProvider.getUserId(), id);
        return ApiResponse.ok("Đã đọc", null);
    }

    /**
     * 2026-07-16 - chu nha "khieu nai" phan hoi lai 1 thong bao cua admin ve
     * phong nay (nut "Thong bao tu admin" tren the phong -> popup -> "Khieu nai").
     */
    @PostMapping("/{id}/appeals")
    public ApiResponse<RoomAppealResponse> submitAppeal(@PathVariable Long id, @Valid @RequestBody RoomAppealRequest request) {
        User me = currentUserProvider.getUser();
        return ApiResponse.ok("Đã gửi khiếu nại", roomAppealService.submit(me, id, request));
    }

    /** yeu cau 2/3 - chu nha sua lai phong dang PENDING_REVIEW/HIDDEN_BY_ADMIN va luu lai de duoc duyet lai. */
    @PutMapping("/{id}/resubmit")
    public ApiResponse<RoomResponse> resubmit(@PathVariable Long id, @Valid @RequestBody RoomRequest request) {
        User me = currentUserProvider.getUser();
        return ApiResponse.ok("Đã gửi lại để xét duyệt", roomService.resubmitRoom(me.getId(), id, request));
    }

    /** H2/H3/H13/H14 - chi tiet 1 phong, khong can dang nhap. */
    @GetMapping("/{id}")
    public ApiResponse<RoomResponse> detail(@PathVariable Long id,
                                             @RequestParam(required = false) Double viewerLat,
                                             @RequestParam(required = false) Double viewerLng) {
        return ApiResponse.ok(roomService.getDetail(id, currentUserProvider.getUserIdOrNull(), viewerLat, viewerLng));
    }

    /** H28 - them phong moi. */
    @PostMapping
    public ApiResponse<RoomResponse> create(@Valid @RequestBody RoomRequest request) {
        User me = currentUserProvider.getUser();
        return ApiResponse.ok("Thêm phòng thành công", roomService.createRoom(me, request));
    }

    /** H29 - sua thong tin phong. */
    @PutMapping("/{id}")
    public ApiResponse<RoomResponse> update(@PathVariable Long id, @Valid @RequestBody RoomRequest request) {
        User me = currentUserProvider.getUser();
        return ApiResponse.ok("Cập nhật thành công", roomService.updateRoom(me.getId(), id, request));
    }

    /** H30 - xoa phong (chi khi dang trong). */
    @DeleteMapping("/{id}")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        roomService.deleteRoom(currentUserProvider.getUserId(), id);
        return ApiResponse.ok("Đã xóa phòng", null);
    }
}
