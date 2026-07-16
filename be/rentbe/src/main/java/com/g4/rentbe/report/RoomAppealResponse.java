package com.g4.rentbe.report;

import java.time.Instant;

/** Admin Web - trang "Khiếu nại chủ nhà" doc noi dung chu nha gui phan hoi lai thong bao. */
public record RoomAppealResponse(
        Long id, Long roomId, String roomTitle,
        Long ownerId, String ownerName, String ownerPhone,
        String content, String imageUrl, Instant createdAt
) {
    public static RoomAppealResponse from(RoomAppeal a) {
        return new RoomAppealResponse(
                a.getId(), a.getRoom().getId(), a.getRoom().getTitle(),
                a.getOwner().getId(), a.getOwner().getName(), a.getOwner().getPhone(),
                a.getContent(), a.getImageUrl(), a.getCreatedAt()
        );
    }
}
