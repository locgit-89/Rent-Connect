package com.g4.rentbe.room;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.common.enums.RoomStatus;
import com.g4.rentbe.report.RoomAppealResponse;
import com.g4.rentbe.report.RoomAppealService;
import com.g4.rentbe.security.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/** A4 (trang Admin web) - quan ly toan bo phong tren he thong. */
@RestController
@RequestMapping("/api/admin/rooms")
@RequiredArgsConstructor
public class RoomAdminController {

    private final RoomService roomService;
    private final RoomAppealService roomAppealService;
    private final CurrentUserProvider currentUserProvider;

    /** 2026-07-16 - trang "Khiếu nại chủ nhà" cua Admin Web: doc noi dung chu nha gui phan hoi lai thong bao. */
    @GetMapping("/appeals")
    public ApiResponse<List<RoomAppealResponse>> appeals() {
        return ApiResponse.ok(roomAppealService.adminList());
    }

    @GetMapping
    public ApiResponse<List<RoomResponse>> search(@RequestParam(required = false) RoomStatus status,
                                                   @RequestParam(required = false) Long ownerId,
                                                   @RequestParam(required = false) String query) {
        return ApiResponse.ok(roomService.adminSearch(status, ownerId, query));
    }

    @GetMapping("/{id}")
    public ApiResponse<RoomResponse> detail(@PathVariable Long id) {
        return ApiResponse.ok(roomService.getDetail(id, null, null, null));
    }

    /** yeu cau 3 - trang "Xet duyet phong": danh sach cho PENDING_ADMIN_REVIEW. */
    @GetMapping("/pending-review")
    public ApiResponse<List<RoomResponse>> pendingReview() {
        return ApiResponse.ok(roomService.adminPendingReview());
    }

    public record NotifyRequest(String content) {
    }

    /** yeu cau 3 - nut "Gui thong bao toi chu nha" trong popup thong tin phong (Bao cao phong / Xet duyet phong). */
    @PostMapping("/{id}/notify")
    public ApiResponse<Void> notify(@PathVariable Long id, @RequestBody NotifyRequest request) {
        roomService.adminNotifyOwner(currentUserProvider.getUser(), id, request.content());
        return ApiResponse.ok("Đã gửi thông báo", null);
    }

    /** yeu cau 3 - nut "An phong". */
    @PostMapping("/{id}/hide")
    public ApiResponse<Void> hide(@PathVariable Long id, @RequestBody(required = false) NotifyRequest request) {
        roomService.adminHide(currentUserProvider.getUser(), id, request == null ? null : request.content());
        return ApiResponse.ok("Đã ẩn phòng", null);
    }

    /** yeu cau 3 - nut "Chap nhan". */
    @PostMapping("/{id}/approve")
    public ApiResponse<Void> approve(@PathVariable Long id) {
        roomService.adminApprove(currentUserProvider.getUser(), id);
        return ApiResponse.ok("Đã chấp nhận, phòng hiển thị lại trên bản đồ", null);
    }

    /** yeu cau 6 - nut "Gui thong bao" trong trang Phong: gui tin nhan that + vo hieu hoa vinh vien phong nay. */
    @PostMapping("/{id}/disable")
    public ApiResponse<Void> disable(@PathVariable Long id, @RequestBody NotifyRequest request) {
        roomService.adminNotifyAndDisable(currentUserProvider.getUser(), id, request.content());
        return ApiResponse.ok("Đã gửi thông báo và vô hiệu hóa phòng", null);
    }

    @PutMapping("/{id}")
    public ApiResponse<RoomResponse> update(@PathVariable Long id, @Valid @RequestBody RoomRequest request) {
        return ApiResponse.ok("Đã cập nhật thông tin phòng",
                roomService.adminUpdate(currentUserProvider.getUser(), id, request));
    }

    @DeleteMapping("/{id}")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        roomService.adminDelete(currentUserProvider.getUser(), id);
        return ApiResponse.ok("Đã xóa phòng", null);
    }
}
