package com.g4.rentbe.config;

import com.g4.rentbe.security.JwtHandshakeHandler;
import com.g4.rentbe.security.JwtHandshakeInterceptor;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Configuration;
import org.springframework.messaging.simp.config.MessageBrokerRegistry;
import org.springframework.web.socket.config.annotation.EnableWebSocketMessageBroker;
import org.springframework.web.socket.config.annotation.StompEndpointRegistry;
import org.springframework.web.socket.config.annotation.WebSocketMessageBrokerConfigurer;

/**
 * STOMP over WebSocket tai /ws - dung chung cho chat (H20/H26/H31/H34/H46) va
 * signaling WebRTC (H21/H35). Xac thuc bang JWT ngay o buoc bat tay WebSocket
 * (JwtHandshakeInterceptor + JwtHandshakeHandler) - KHONG dung ChannelInterceptor
 * tren STOMP CONNECT frame, vi Principal gan qua cach do khong duoc
 * StompSubProtocolHandler tai su dung cho cac frame sau CONNECT (da xac nhan
 * bang test thuc te: gui /app/chat.send qua STOMP CONNECT hop le van nem
 * NullPointerException lien tuc).
 */
@Configuration
@EnableWebSocketMessageBroker
@RequiredArgsConstructor
public class WebSocketConfig implements WebSocketMessageBrokerConfigurer {

    private final JwtHandshakeInterceptor jwtHandshakeInterceptor;
    private final JwtHandshakeHandler jwtHandshakeHandler;

    @Override
    public void registerStompEndpoints(StompEndpointRegistry registry) {
        registry.addEndpoint("/ws")
                .setAllowedOriginPatterns("*")
                .addInterceptors(jwtHandshakeInterceptor)
                .setHandshakeHandler(jwtHandshakeHandler);
    }

    @Override
    public void configureMessageBroker(MessageBrokerRegistry registry) {
        registry.enableSimpleBroker("/topic", "/queue");
        registry.setApplicationDestinationPrefixes("/app");
        registry.setUserDestinationPrefix("/user");
    }
}
