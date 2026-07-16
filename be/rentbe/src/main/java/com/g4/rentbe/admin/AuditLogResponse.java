package com.g4.rentbe.admin;

import java.time.Instant;

public record AuditLogResponse(
        Long id, Long adminId, String adminName, String action,
        String targetType, Long targetId, String detail, Instant createdAt
) {
    public static AuditLogResponse from(AuditLog log) {
        return new AuditLogResponse(log.getId(), log.getAdmin().getId(), log.getAdmin().getName(),
                log.getAction(), log.getTargetType(), log.getTargetId(), log.getDetail(), log.getCreatedAt());
    }
}
