package com.g4.rentbe.message;

import lombok.RequiredArgsConstructor;
import org.springframework.messaging.handler.annotation.MessageMapping;
import org.springframework.messaging.handler.annotation.Payload;
import org.springframework.stereotype.Controller;

import java.security.Principal;

/** Gui tin nhan realtime qua STOMP: client goi /app/chat.send, nhan qua /user/queue/messages (xem WebSocketConfig). */
@Controller
@RequiredArgsConstructor
public class MessageWsController {

    private final MessageService messageService;

    @MessageMapping("/chat.send")
    public void send(@Payload SendMessageRequest request, Principal principal) {
        Long senderId = Long.valueOf(principal.getName());
        messageService.send(senderId, request.receiverId(), request.content());
    }
}
