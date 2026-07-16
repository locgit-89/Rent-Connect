package com.g4.rentbe.notification;

import com.g4.rentbe.common.enums.NotificationType;

import java.time.Instant;

/** Mau the hien o FE: CONTRACT_NEW=xanh, CONTRACT_AMEND=vang, CONTRACT_END=do. pending=true khi con Xac nhan/Huy (H27A). */
public record NotificationResponse(
        Long id, Long roomId, String roomTitle, NotificationType type, String title,
        String content, boolean read, boolean pending, Long relatedTempId, Long contractId, Instant createdAt
) {
}
