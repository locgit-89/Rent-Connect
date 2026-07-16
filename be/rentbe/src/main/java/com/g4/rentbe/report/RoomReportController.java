package com.g4.rentbe.report;

import com.g4.rentbe.comment.ReportRequest;
import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/rooms/{roomId}/reports")
@RequiredArgsConstructor
public class RoomReportController {

    private final RoomReportService roomReportService;
    private final CurrentUserProvider currentUserProvider;

    @PostMapping
    public ApiResponse<Void> report(@PathVariable Long roomId, @Valid @RequestBody ReportRequest request) {
        roomReportService.report(currentUserProvider.getUserId(), roomId, request.reason());
        return ApiResponse.ok("Đã gửi báo cáo vi phạm cho Admin kiểm tra", null);
    }
}
