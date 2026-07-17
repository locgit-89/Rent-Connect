package com.g4.rentbe.report;

import com.g4.rentbe.common.enums.ReportStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface RoomReportRepository extends JpaRepository<RoomReport, Long> {

    // JOIN FETCH room/reporter ngay trong cau truy van - open-in-view=false nen
    // session dong ngay sau khi repository tra ve, neu de lazy thi
    // RoomReportResponse.from() (chay o Controller, ngoai transaction) se nem
    // LazyInitializationException "no session" khi doc room.getTitle()/reporter.getName().
    @Query("SELECT r FROM RoomReport r JOIN FETCH r.room JOIN FETCH r.reporter WHERE r.status = :status")
    List<RoomReport> findByStatus(@Param("status") ReportStatus status);

    /** yeu cau 6 - tong so lan bi bao cao tu truoc toi gio (khong phan biet trang thai), hien trong trang Phong cua Admin. */
    long countByRoomId(Long roomId);

    /** yeu cau 3 - danh sach bao cao PENDING cua 1 phong, de dong lai khi admin da xu ly qua popup. */
    List<RoomReport> findByRoomIdAndStatus(Long roomId, ReportStatus status);
}
