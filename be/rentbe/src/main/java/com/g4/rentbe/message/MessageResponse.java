package com.g4.rentbe.message;

import com.g4.rentbe.common.enums.NotificationType;

import java.time.Instant;

public record MessageResponse(
        Long id, Long senderId, String senderName, Long receiverId, Long roomId,
        NotificationType notificationType,
        String content, String imageUrl, boolean system, boolean read, Instant createdAt
) {
    public static MessageResponse from(Message m) {
        return new MessageResponse(
                m.getId(),
                m.getSender() != null ? m.getSender().getId() : null,
                m.getSender() != null ? m.getSender().getName() : "He thong",
                m.getReceiver().getId(),
                m.getRoom() != null ? m.getRoom().getId() : null,
                m.getNotification() != null ? m.getNotification().getType() : null,
                m.getContent(),
                m.getImageUrl(),
                m.isSystem(),
                m.isRead(),
                m.getCreatedAt()
        );
    }
}
