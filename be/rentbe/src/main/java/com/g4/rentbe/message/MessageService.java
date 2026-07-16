package com.g4.rentbe.message;

import com.g4.rentbe.common.enums.ContractStatus;
import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.contract.ContractRepository;
import com.g4.rentbe.user.User;
import com.g4.rentbe.user.UserService;
import lombok.RequiredArgsConstructor;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** H17/H20/H26/H31/H34/H46 - chat giua chu nha va khach thue qua WebSocket (STOMP). */
@Service
@RequiredArgsConstructor
public class MessageService {

    private final MessageRepository messageRepository;
    private final UserService userService;
    private final ContractRepository contractRepository;
    private final SimpMessagingTemplate messagingTemplate;

    public MessageResponse send(Long senderId, Long receiverId, String content) {
        if (senderId.equals(receiverId)) {
            throw ApiException.badRequest("Không thể tự nhắn tin cho chính mình");
        }
        User sender = userService.getById(senderId);
        User receiver = userService.getById(receiverId);
        Message message = messageRepository.save(Message.builder()
                .sender(sender)
                .receiver(receiver)
                .content(content)
                .build());
        MessageResponse response = MessageResponse.from(message);
        messagingTemplate.convertAndSendToUser(String.valueOf(receiverId), "/queue/messages", response);
        return response;
    }

    /** H46 - gui cho tat ca khach dang co hop dong ACTIVE voi chu nha nay. */
    public void broadcastToActiveTenants(Long ownerId, String content) {
        List<Long> tenantIds = contractRepository.findByOwnerIdAndStatus(ownerId, ContractStatus.ACTIVE).stream()
                .map(c -> c.getTenant().getId())
                .distinct()
                .toList();
        for (Long tenantId : tenantIds) {
            send(ownerId, tenantId, content);
        }
    }

    @Transactional(readOnly = true)
    public List<MessageResponse> conversation(Long userA, Long userB) {
        return messageRepository.findConversation(userA, userB).stream().map(MessageResponse::from).toList();
    }

    public void markConversationRead(Long readerId, Long otherUserId) {
        List<Message> unread = messageRepository.findBySenderIdAndReceiverIdAndReadFalse(otherUserId, readerId);
        unread.forEach(m -> m.setRead(true));
        messageRepository.saveAll(unread);
    }

    /** H17/H31 - danh sach hoi thoai, moi nguoi tung tuong tac 1 the, moi nhat len dau. */
    @Transactional(readOnly = true)
    public List<InboxItemResponse> inbox(Long userId) {
        List<Message> all = messageRepository.findAllForUser(userId);
        Map<Long, InboxItemResponse> byCounterpart = new LinkedHashMap<>();
        Map<Long, Long> roomIdByCounterpart = new java.util.HashMap<>();

        for (Message m : all) {
            boolean isSystemMsg = m.getSender() == null;
            Long counterpartId = isSystemMsg ? 0L
                    : (m.getSender().getId().equals(userId) ? m.getReceiver().getId() : m.getSender().getId());
            if (m.getRoom() != null) {
                // all da sap xep desc theo thoi gian -> gia tri dau tien gap la roomId gan nhat.
                roomIdByCounterpart.putIfAbsent(counterpartId, m.getRoom().getId());
            }
            if (byCounterpart.containsKey(counterpartId)) {
                continue; // da lay tin moi nhat cua nguoi nay
            }
            User counterpart = isSystemMsg ? null : (m.getSender().getId().equals(userId) ? m.getReceiver() : m.getSender());
            boolean unread = !m.isRead() && m.getReceiver().getId().equals(userId);
            byCounterpart.put(counterpartId, new InboxItemResponse(
                    counterpartId,
                    isSystemMsg ? "He thong" : counterpart.getName(),
                    isSystemMsg ? null : counterpart.getAvatarUrl(),
                    m.getContent(),
                    m.getCreatedAt(),
                    unread,
                    null
            ));
        }
        return byCounterpart.entrySet().stream()
                .map(e -> {
                    InboxItemResponse item = e.getValue();
                    return new InboxItemResponse(item.otherUserId(), item.otherUserName(), item.otherUserAvatarUrl(),
                            item.lastMessageContent(), item.lastMessageAt(), item.unread(),
                            roomIdByCounterpart.get(e.getKey()));
                })
                .sorted(Comparator.comparing(InboxItemResponse::lastMessageAt).reversed())
                .toList();
    }

    /** Loi 9 - so tin nhan chua doc, dung cho badge tren icon Tin nhan (main.dart RootScreen). */
    @Transactional(readOnly = true)
    public int unreadCount(Long userId) {
        return messageRepository.countByReceiverIdAndReadFalse(userId);
    }

    /**
     * Tin he thong khong gan duoc nguoi gui tu nhien (vd canh bao Admin xoa
     * phong vi pham - xem AdminService). Man hinh SystemMessagesScreen (FE)
     * mo doc-only cho nhom nay thay vi khong lam gi khi bam vao (Loi 1).
     */
    @Transactional
    public List<MessageResponse> systemOnly(Long userId) {
        List<Message> messages = messageRepository.findBySenderIsNullAndReceiverIdOrderByCreatedAtDesc(userId);
        messages.forEach(m -> m.setRead(true));
        messageRepository.saveAll(messages);
        return messages.stream().map(MessageResponse::from).toList();
    }
}
