package com.g4.rentbe.message;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/messages")
@RequiredArgsConstructor
public class MessageController {

    private final MessageService messageService;
    private final CurrentUserProvider currentUserProvider;

    /** H17/H31 - danh sach hoi thoai. */
    @GetMapping("/inbox")
    public ApiResponse<List<InboxItemResponse>> inbox() {
        return ApiResponse.ok(messageService.inbox(currentUserProvider.getUserId()));
    }

    /** Loi 9 - so luong dung cho badge tren icon Tin nhan. */
    @GetMapping("/unread-count")
    public ApiResponse<Integer> unreadCount() {
        return ApiResponse.ok(messageService.unreadCount(currentUserProvider.getUserId()));
    }

    /** Tin he thong khong co nguoi gui tu nhien (vd canh bao Admin) - xem MessageService.systemOnly. */
    @GetMapping("/system")
    public ApiResponse<List<MessageResponse>> systemOnly() {
        return ApiResponse.ok(messageService.systemOnly(currentUserProvider.getUserId()));
    }

    /** H20/H26/H34 - lich su tin nhan voi 1 nguoi + tu dong danh dau da doc. */
    @GetMapping("/conversation/{otherUserId}")
    public ApiResponse<List<MessageResponse>> conversation(@PathVariable Long otherUserId) {
        Long me = currentUserProvider.getUserId();
        messageService.markConversationRead(me, otherUserId);
        return ApiResponse.ok(messageService.conversation(me, otherUserId));
    }

    /** Gui tin nhan qua REST (fallback khi khong dung STOMP /app/chat.send). */
    @PostMapping
    public ApiResponse<MessageResponse> send(@Valid @RequestBody SendMessageRequest request) {
        return ApiResponse.ok(messageService.send(currentUserProvider.getUserId(), request.receiverId(), request.content()));
    }

    /** H46 - chu nha nhan tin cho tat ca khach dang thue. */
    @PostMapping("/broadcast")
    public ApiResponse<Void> broadcast(@Valid @RequestBody BroadcastRequest request) {
        messageService.broadcastToActiveTenants(currentUserProvider.getUserId(), request.content());
        return ApiResponse.ok("Đã gửi thông báo cho tất cả khách đang thuê", null);
    }
}
