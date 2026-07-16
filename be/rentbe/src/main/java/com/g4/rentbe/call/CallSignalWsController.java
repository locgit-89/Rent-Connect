package com.g4.rentbe.call;

import lombok.RequiredArgsConstructor;
import org.springframework.messaging.handler.annotation.MessageMapping;
import org.springframework.messaging.handler.annotation.Payload;
import org.springframework.stereotype.Controller;

import java.security.Principal;

/** WebRTC signaling relay: client goi /app/call.signal, nhan qua /user/queue/call-signal. */
@Controller
@RequiredArgsConstructor
public class CallSignalWsController {

    private final CallService callService;

    @MessageMapping("/call.signal")
    public void signal(@Payload CallSignalMessage message, Principal principal) {
        Long fromUserId = Long.valueOf(principal.getName());
        callService.relaySignal(fromUserId, message);
    }
}
