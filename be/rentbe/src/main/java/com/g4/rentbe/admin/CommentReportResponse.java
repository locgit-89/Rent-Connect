package com.g4.rentbe.admin;

import com.g4.rentbe.comment.CommentReport;

import java.time.Instant;

public record CommentReportResponse(Long id, Long commentId, String commentContent, Long reporterId,
                                     String reporterName, String reason, Instant createdAt) {

    public static CommentReportResponse from(CommentReport r) {
        return new CommentReportResponse(r.getId(), r.getComment().getId(), r.getComment().getContent(),
                r.getReporter().getId(), r.getReporter().getName(), r.getReason(), r.getCreatedAt());
    }
}
