package com.g4.rentbe.message;

import java.time.Instant;

/** H17/H31 - moi the la 1 nguoi da tung tuong tac; unread=true thi the mau xanh, nguoc lai mau trang xam. */
public record InboxItemResponse(
        Long otherUserId, String otherUserName, String otherUserAvatarUrl,
        String lastMessageContent, Instant lastMessageAt, boolean unread, Long roomId
) {
}
