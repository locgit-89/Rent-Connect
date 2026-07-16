package com.g4.rentbe.notification;

import com.g4.rentbe.common.enums.NotificationType;
import com.g4.rentbe.contract.Contract;
import com.g4.rentbe.contract.ContractTempRepository;
import com.g4.rentbe.message.SystemMessageService;
import com.g4.rentbe.room.Room;
import com.g4.rentbe.user.User;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Sinh thong bao xanh/vang/do cho khach thue (H27A) + tin nhan he thong tu dong
 * trong tab Tin nhan kem cham do (bo sung 06/07/2026).
 */
@Service
@RequiredArgsConstructor
public class NotificationService {

    private static final String MSG_OPEN_TO_CONFIRM = "Mở hợp đồng để xác nhận";
    private static final String MSG_CANCELLED = "Hợp đồng thuê nhà của bạn đã được hủy thành công";

    private final NotificationRepository notificationRepository;
    private final ContractTempRepository contractTempRepository;
    private final SystemMessageService systemMessageService;

    public Notification notifyContractEvent(User tenant, Room room, Contract contract, Long relatedTempId,
                                             NotificationType type, String title, String content) {
        Notification notification = notificationRepository.save(Notification.builder()
                .user(tenant)
                .room(room)
                .contract(contract)
                .relatedTempId(relatedTempId)
                .type(type)
                .title(title)
                .content(content)
                .build());

        String autoText = type == NotificationType.CONTRACT_END ? MSG_CANCELLED : MSG_OPEN_TO_CONFIRM;
        systemMessageService.send(room.getOwner(), tenant, room, autoText, notification);
        return notification;
    }

    /** Khi khach/chu nha huy 1 yeu cau dang cho xu ly -> thong bao xanh/vang tuong ung bien mat (H27A). */
    public void deletePendingNotifications(Long roomId, Long tenantId, Long relatedTempId) {
        notificationRepository.deleteAll(
                notificationRepository.findByRoomIdAndUserIdAndRelatedTempId(roomId, tenantId, relatedTempId));
    }

    /**
     * Loi 2 - khi khach xac nhan hop dong moi (H33 CREATE), gan hop dong vua
     * tao vao dung notification goc (luc tao chi co relatedTempId, chua co
     * contract) de H27B con mo lai duoc chi tiet ngay ca sau khi hop dong da
     * ket thuc - khong con phu thuoc vao "hop dong dang ACTIVE cua phong".
     */
    @Transactional
    public void linkContractToTempNotification(Long relatedTempId, Contract contract) {
        notificationRepository.findByRelatedTempId(relatedTempId).ifPresent(n -> {
            n.setContract(contract);
            notificationRepository.save(n);
        });
    }

    @Transactional(readOnly = true)
    public java.util.List<NotificationResponse> list(Long userId) {
        return notificationRepository.findByUserIdOrderByCreatedAtDesc(userId).stream()
                .map(this::toResponse)
                .toList();
    }

    public void markRead(Long userId, Long notificationId) {
        Notification n = notificationRepository.findById(notificationId).orElseThrow();
        if (n.getUser().getId().equals(userId)) {
            n.setRead(true);
            notificationRepository.save(n);
        }
    }

    private NotificationResponse toResponse(Notification n) {
        boolean pending = n.getRelatedTempId() != null && contractTempRepository.existsById(n.getRelatedTempId());
        return new NotificationResponse(
                n.getId(),
                n.getRoom() != null ? n.getRoom().getId() : null,
                n.getRoom() != null ? n.getRoom().getTitle() : null,
                n.getType(),
                n.getTitle(),
                n.getContent(),
                n.isRead(),
                pending,
                n.getRelatedTempId(),
                n.getContract() != null ? n.getContract().getId() : null,
                n.getCreatedAt()
        );
    }
}
