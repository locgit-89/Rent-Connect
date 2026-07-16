package com.g4.rentbe.call;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/calls")
@RequiredArgsConstructor
public class CallController {

    private final CallService callService;
    private final CurrentUserProvider currentUserProvider;

    /** H21/H35 - bat dau goi. */
    @PostMapping
    public ApiResponse<CallResponse> initiate(@Valid @RequestBody InitiateCallRequest request) {
        return ApiResponse.ok(callService.initiate(currentUserProvider.getUserId(), request.receiverId()));
    }

    @PostMapping("/{id}/answer")
    public ApiResponse<CallResponse> answer(@PathVariable Long id) {
        return ApiResponse.ok(callService.answer(currentUserProvider.getUserId(), id));
    }

    @PostMapping("/{id}/end")
    public ApiResponse<CallResponse> end(@PathVariable Long id, @RequestBody(required = false) EndCallRequest request) {
        int duration = request == null ? 0 : request.durationSeconds();
        return ApiResponse.ok(callService.end(currentUserProvider.getUserId(), id, duration));
    }

    /** H18/H32 - lich su cuoc goi. */
    @GetMapping("/history")
    public ApiResponse<List<CallResponse>> history() {
        return ApiResponse.ok(callService.history(currentUserProvider.getUserId()));
    }

    /** Loi 9 - so cuoc goi nho chua xem, dung cho badge. */
    @GetMapping("/missed-count")
    public ApiResponse<Integer> missedCount() {
        return ApiResponse.ok(callService.missedCount(currentUserProvider.getUserId()));
    }

    /** Goi khi mo trang lich su cuoc goi - xoa badge. */
    @PostMapping("/mark-seen")
    public ApiResponse<Void> markSeen() {
        callService.markMissedSeen(currentUserProvider.getUserId());
        return ApiResponse.ok("Đã đánh dấu đã xem", null);
    }
}
