package com.g4.rentbe.admin;

import com.g4.rentbe.comment.Comment;
import com.g4.rentbe.comment.CommentRepository;
import com.g4.rentbe.comment.CommentReport;
import com.g4.rentbe.comment.CommentReportRepository;
import com.g4.rentbe.common.enums.ReportStatus;
import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.message.SystemMessageService;
import com.g4.rentbe.report.RoomReport;
import com.g4.rentbe.report.RoomReportRepository;
import com.g4.rentbe.room.Room;
import com.g4.rentbe.room.RoomRepository;
import com.g4.rentbe.user.User;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/** H14B/H24C/H24D - Admin duyet bao cao vi pham phong va nhan xet. */
@Service
@RequiredArgsConstructor
public class AdminService {

    private final RoomReportRepository roomReportRepository;
    private final CommentReportRepository commentReportRepository;
    private final CommentRepository commentRepository;
    private final RoomRepository roomRepository;
    private final SystemMessageService systemMessageService;
    private final AuditLogService auditLogService;

    public List<RoomReport> pendingRoomReports() {
        return roomReportRepository.findByStatus(ReportStatus.PENDING);
    }

    public List<CommentReport> pendingCommentReports() {
        return commentReportRepository.findByStatus(ReportStatus.PENDING);
    }

    @Transactional
    public void resolveRoomReport(User admin, Long reportId, boolean approve) {
        RoomReport report = roomReportRepository.findById(reportId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy báo cáo"));
        if (report.getStatus() != ReportStatus.PENDING) {
            throw ApiException.badRequest("Báo cáo này đã được xử lý");
        }
        if (approve) {
            Room room = report.getRoom();
            // room=null - xem giai thich chi tiet trong RoomService.adminDelete
            // (cung mot loi TransientPropertyValueException neu gan Message
            // vao Room sap bi xoa trong cung transaction).
            systemMessageService.send(null, room.getOwner(), null,
                    "Phòng \"" + room.getTitle() + "\" của bạn đã bị xóa do vi phạm tiêu chuẩn cộng đồng", null);
            roomRepository.delete(room);
            report.setStatus(ReportStatus.RESOLVED);
        } else {
            report.setStatus(ReportStatus.REJECTED);
        }
        roomReportRepository.save(report);
        auditLogService.log(admin, approve ? "DUYET_BAO_CAO_PHONG" : "TU_CHOI_BAO_CAO_PHONG",
                "ROOM_REPORT", reportId, null);
    }

    @Transactional
    public void resolveCommentReport(User admin, Long reportId, boolean approve) {
        CommentReport report = commentReportRepository.findById(reportId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy báo cáo"));
        if (report.getStatus() != ReportStatus.PENDING) {
            throw ApiException.badRequest("Báo cáo này đã được xử lý");
        }
        if (approve) {
            Comment comment = report.getComment();
            comment.setDeleted(true);
            commentRepository.save(comment);
            report.setStatus(ReportStatus.RESOLVED);
        } else {
            report.setStatus(ReportStatus.REJECTED);
        }
        commentReportRepository.save(report);
        auditLogService.log(admin, approve ? "DUYET_BAO_CAO_BINH_LUAN" : "TU_CHOI_BAO_CAO_BINH_LUAN",
                "COMMENT_REPORT", reportId, null);
    }
}
