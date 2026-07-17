package com.g4.rentbe.admin;

import com.g4.rentbe.comment.CommentReportRepository;
import com.g4.rentbe.common.enums.ContractStatus;
import com.g4.rentbe.common.enums.OwnerVerificationStatus;
import com.g4.rentbe.common.enums.ReportStatus;
import com.g4.rentbe.common.enums.RoomStatus;
import com.g4.rentbe.contract.ContractRepository;
import com.g4.rentbe.report.RoomReportRepository;
import com.g4.rentbe.room.RoomRepository;
import com.g4.rentbe.user.UserRepository;
import com.g4.rentbe.verification.OwnerVerificationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** A2 - tinh toan so lieu thong ke cho Dashboard Admin. */
@Service
@RequiredArgsConstructor
public class AdminStatsService {

    private final UserRepository userRepository;
    private final RoomRepository roomRepository;
    private final ContractRepository contractRepository;
    private final RoomReportRepository roomReportRepository;
    private final CommentReportRepository commentReportRepository;
    private final OwnerVerificationRepository ownerVerificationRepository;

    @Transactional(readOnly = true)
    public AdminStatsResponse getStats() {
        long pendingRoomReports = roomReportRepository.findByStatus(ReportStatus.PENDING).size();
        long pendingCommentReports = commentReportRepository.findByStatus(ReportStatus.PENDING).size();
        return new AdminStatsResponse(
                userRepository.count(),
                roomRepository.countDistinctOwners(),
                contractRepository.countDistinctTenants(),
                roomRepository.countByStatus(RoomStatus.AVAILABLE),
                roomRepository.countByStatus(RoomStatus.PENDING_CONFIRMATION),
                roomRepository.countByStatus(RoomStatus.RENTED),
                contractRepository.countByStatus(ContractStatus.ACTIVE),
                pendingRoomReports,
                pendingCommentReports,
                pendingRoomReports + pendingCommentReports,
                roomRepository.sumPriceByStatus(RoomStatus.RENTED),
                ownerVerificationRepository.findAllByStatusWithUser(OwnerVerificationStatus.PENDING).size(),
                ownerVerificationRepository.findAllByStatusWithUser(OwnerVerificationStatus.VERIFIED).size(),
                ownerVerificationRepository.findAllByStatusWithUser(OwnerVerificationStatus.REJECTED).size(),
                roomRepository.countByStatus(RoomStatus.PENDING_REVIEW),
                roomRepository.countByStatus(RoomStatus.PENDING_ADMIN_REVIEW)
        );
    }
}
