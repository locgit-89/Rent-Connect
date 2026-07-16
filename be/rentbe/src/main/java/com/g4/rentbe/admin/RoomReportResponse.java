package com.g4.rentbe.admin;

import com.g4.rentbe.report.RoomReport;

import java.time.Instant;

public record RoomReportResponse(Long id, Long roomId, String roomTitle, Long reporterId, String reporterName,
                                  String reason, Instant createdAt) {

    public static RoomReportResponse from(RoomReport r) {
        return new RoomReportResponse(r.getId(), r.getRoom().getId(), r.getRoom().getTitle(),
                r.getReporter().getId(), r.getReporter().getName(), r.getReason(), r.getCreatedAt());
    }
}
