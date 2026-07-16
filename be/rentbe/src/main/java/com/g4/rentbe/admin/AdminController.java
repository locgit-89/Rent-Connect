package com.g4.rentbe.admin;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/admin")
@RequiredArgsConstructor
public class AdminController {

    private final AdminService adminService;
    private final AuditLogService auditLogService;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping("/room-reports")
    public ApiResponse<List<RoomReportResponse>> roomReports() {
        return ApiResponse.ok(adminService.pendingRoomReports().stream().map(RoomReportResponse::from).toList());
    }

    @PostMapping("/room-reports/{id}/resolve")
    public ApiResponse<Void> resolveRoomReport(@PathVariable Long id, @Valid @RequestBody ResolveReportRequest request) {
        adminService.resolveRoomReport(currentUserProvider.getUser(), id, request.approve());
        return ApiResponse.ok("Đã xử lý báo cáo", null);
    }

    @GetMapping("/comment-reports")
    public ApiResponse<List<CommentReportResponse>> commentReports() {
        return ApiResponse.ok(adminService.pendingCommentReports().stream().map(CommentReportResponse::from).toList());
    }

    @PostMapping("/comment-reports/{id}/resolve")
    public ApiResponse<Void> resolveCommentReport(@PathVariable Long id, @Valid @RequestBody ResolveReportRequest request) {
        adminService.resolveCommentReport(currentUserProvider.getUser(), id, request.approve());
        return ApiResponse.ok("Đã xử lý báo cáo", null);
    }

    /** A9 - nhat ky xu ly cua admin, moi nhat truoc. */
    @GetMapping("/audit-logs")
    public ApiResponse<List<AuditLogResponse>> auditLogs() {
        return ApiResponse.ok(auditLogService.list());
    }
}
