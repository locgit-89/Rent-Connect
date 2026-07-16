package com.g4.rentbe.call;

import com.g4.rentbe.common.enums.CallStatus;
import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.user.User;
import com.g4.rentbe.user.UserService;
import lombok.RequiredArgsConstructor;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.List;

/** H18/H21/H25/H32/H35/H44/H45 - goi dien qua WebRTC, backend chi lam signaling + luu lich su. */
@Service
@RequiredArgsConstructor
public class CallService {

    private final CallRepository callRepository;
    private final UserService userService;
    private final SimpMessagingTemplate messagingTemplate;

    public CallResponse initiate(Long callerId, Long receiverId) {
        if (callerId.equals(receiverId)) {
            throw ApiException.badRequest("Không thể tự gọi cho chính mình");
        }
        User caller = userService.getById(callerId);
        User receiver = userService.getById(receiverId);
        Call call = callRepository.save(Call.builder()
                .caller(caller)
                .receiver(receiver)
                .status(CallStatus.MISSED)
                .startedAt(Instant.now())
                .build());
        CallResponse response = CallResponse.from(call);
        messagingTemplate.convertAndSendToUser(String.valueOf(receiverId), "/queue/call-incoming", response);
        return response;
    }

    public CallResponse answer(Long actorId, Long callId) {
        Call call = getOrThrow(callId);
        if (!call.getReceiver().getId().equals(actorId)) {
            throw ApiException.forbidden("Chi nguoi nhan cuoc goi moi duoc tra loi");
        }
        call.setStatus(CallStatus.ANSWERED);
        callRepository.save(call);
        return CallResponse.from(call);
    }

    public CallResponse end(Long actorId, Long callId, int durationSeconds) {
        Call call = getOrThrow(callId);
        if (!call.getCaller().getId().equals(actorId) && !call.getReceiver().getId().equals(actorId)) {
            throw ApiException.forbidden("Bạn không thuộc cuộc gọi này");
        }
        call.setEndedAt(Instant.now());
        call.setDurationSeconds(durationSeconds);
        callRepository.save(call);

        Long otherUserId = call.getCaller().getId().equals(actorId) ? call.getReceiver().getId() : call.getCaller().getId();
        messagingTemplate.convertAndSendToUser(String.valueOf(otherUserId), "/queue/call-ended", CallResponse.from(call));
        return CallResponse.from(call);
    }

    @Transactional(readOnly = true)
    public List<CallResponse> history(Long userId) {
        return callRepository.findAllForUser(userId).stream().map(CallResponse::from).toList();
    }

    /** Loi 9 - so cuoc goi nho chua xem, dung cho badge tren icon Cuoc goi. */
    @Transactional(readOnly = true)
    public int missedCount(Long userId) {
        return callRepository.countByReceiverIdAndStatusAndSeenFalse(userId, CallStatus.MISSED);
    }

    /** Goi khi CallsHistoryScreen tai xong - xoa badge. */
    @Transactional
    public void markMissedSeen(Long userId) {
        List<Call> calls = callRepository.findByReceiverIdAndStatusAndSeenFalse(userId, CallStatus.MISSED);
        calls.forEach(c -> c.setSeen(true));
        callRepository.saveAll(calls);
    }

    /** Chuyen tiep SDP offer/answer/ice-candidate giua 2 dau may (khong luu DB). */
    public void relaySignal(Long fromUserId, CallSignalMessage message) {
        CallSignalMessage forwarded = new CallSignalMessage(message.callId(), message.toUserId(), fromUserId,
                message.type(), message.data());
        messagingTemplate.convertAndSendToUser(String.valueOf(message.toUserId()), "/queue/call-signal", forwarded);
    }

    private Call getOrThrow(Long callId) {
        return callRepository.findById(callId).orElseThrow(() -> ApiException.notFound("Không tìm thấy cuộc gọi"));
    }
}
