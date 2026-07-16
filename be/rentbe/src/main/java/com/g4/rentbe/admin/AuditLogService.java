package com.g4.rentbe.admin;

import com.g4.rentbe.user.User;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.List;

/** A9 - ghi va doc nhat ky xu ly cua admin. Xem AuditLog de biet quy uoc field. */
@Service
@RequiredArgsConstructor
public class AuditLogService {

    private final AuditLogRepository auditLogRepository;

    public void log(User admin, String action, String targetType, Long targetId, String detail) {
        auditLogRepository.save(AuditLog.builder()
                .admin(admin)
                .action(action)
                .targetType(targetType)
                .targetId(targetId)
                .detail(detail)
                .build());
    }

    public List<AuditLogResponse> list() {
        return auditLogRepository.findAllByOrderByCreatedAtDesc().stream().map(AuditLogResponse::from).toList();
    }
}
