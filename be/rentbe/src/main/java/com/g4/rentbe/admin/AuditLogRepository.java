package com.g4.rentbe.admin;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.List;

public interface AuditLogRepository extends JpaRepository<AuditLog, Long> {

    // JOIN FETCH admin - cung ly do nhu RoomReportRepository/
    // CommentReportRepository (xem comment o do): AuditLogResponse.from() doc
    // admin.getName() ngoai transaction (open-in-view=false), can Fetch san
    // de tranh LazyInitializationException.
    @Query("SELECT a FROM AuditLog a JOIN FETCH a.admin ORDER BY a.createdAt DESC")
    List<AuditLog> findAllByOrderByCreatedAtDesc();
}
