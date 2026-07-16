package com.g4.rentbe.message;

import com.g4.rentbe.notification.Notification;
import com.g4.rentbe.room.Room;
import com.g4.rentbe.user.User;
import lombok.RequiredArgsConstructor;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.stereotype.Service;

/**
 * Tao tin nhan he thong tu dong - dung cho thong bao hop dong (H27A -> "Mo hop
 * dong de xac nhan" / "Hop dong thue nha cua ban da duoc huy thanh cong"),
 * thong bao tien nha (H42), thong bao chung (H46)... Luu DB roi day realtime
 * qua STOMP /user/queue/messages de FE hien cham do ngay lap tuc.
 *
 * sender gan dung nguoi lien quan (thuong la chu nha cua phong) de tin nhan
 * nay gom chung vao dung hoi thoai voi nguoi do trong tab Tin nhan (H17/H31),
 * khong bi tach thanh 1 muc "He thong" rieng khong the mo duoc. Chi truyen
 * null khi thuc su khong co nguoi gui tu nhien (vd canh bao tu Admin).
 */
@Service
@RequiredArgsConstructor
public class SystemMessageService {

    private final MessageRepository messageRepository;
    private final SimpMessagingTemplate messagingTemplate;

    public Message send(User sender, User receiver, Room room, String content, Notification notification) {
        return send(sender, receiver, room, content, notification, null);
    }

    /** Yeu cau 1 (2026-07-16) - qua tai co them anh dinh kem (vd anh hoa don dien/nuoc H42). */
    public Message send(User sender, User receiver, Room room, String content, Notification notification, String imageUrl) {
        // Luu y cho noi goi ham nay: neu sap XOA Room ngay sau trong cung
        // transaction, PHAI truyen room=null o day (khong duoc gan Room sap
        // bi remove()) - xem giai thich trong RoomService.adminDelete va
        // AdminService.resolveRoomReport, tranh Hibernate nem
        // TransientPropertyValueException luc flush/commit.
        Message message = messageRepository.save(Message.builder()
                .sender(sender)
                .receiver(receiver)
                .room(room)
                .content(content)
                .imageUrl(imageUrl)
                .system(true)
                .notification(notification)
                .build());
        messagingTemplate.convertAndSendToUser(
                String.valueOf(receiver.getId()), "/queue/messages", MessageResponse.from(message));
        return message;
    }
}
