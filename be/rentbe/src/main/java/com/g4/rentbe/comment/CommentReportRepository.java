package com.g4.rentbe.comment;

import com.g4.rentbe.common.enums.ReportStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface CommentReportRepository extends JpaRepository<CommentReport, Long> {

    // JOIN FETCH comment/reporter - cung ly do nhu RoomReportRepository
    // (xem comment o do): tranh LazyInitializationException khi
    // CommentReportResponse.from() doc comment.getContent()/reporter.getName()
    // ngoai transaction, vi open-in-view=false.
    @Query("SELECT r FROM CommentReport r JOIN FETCH r.comment JOIN FETCH r.reporter WHERE r.status = :status")
    List<CommentReport> findByStatus(@Param("status") ReportStatus status);
}
