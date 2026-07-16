package com.g4.rentbe.comment;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/comments/{commentId}/reports")
@RequiredArgsConstructor
public class CommentReportController {

    private final CommentReportService commentReportService;
    private final CurrentUserProvider currentUserProvider;

    @PostMapping
    public ApiResponse<Void> report(@PathVariable Long commentId, @Valid @RequestBody ReportRequest request) {
        commentReportService.report(currentUserProvider.getUserId(), commentId, request.reason());
        return ApiResponse.ok("Đã gửi báo cáo cho Admin kiểm tra", null);
    }
}
