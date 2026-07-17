package com.g4.rentbe.security;

import org.springframework.http.server.ServerHttpRequest;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.WebSocketHandler;
import org.springframework.web.socket.server.support.DefaultHandshakeHandler;

import java.security.Principal;
import java.util.Map;

/**
 * Gan Principal cho WebSocketSession dua vao userId da xac thuc o
 * JwtHandshakeInterceptor.beforeHandshake - day la co che chinh thuc cua
 * Spring de mot Principal duoc tai su dung xuyen suot phien STOMP (thay vi
 * ChannelInterceptor tren tung frame, khong hoat dong cho cac frame sau
 * CONNECT).
 */
@Component
public class JwtHandshakeHandler extends DefaultHandshakeHandler {

    @Override
    protected Principal determineUser(ServerHttpRequest request, WebSocketHandler wsHandler,
                                       Map<String, Object> attributes) {
        Object userId = attributes.get(JwtHandshakeInterceptor.ATTR_USER_ID);
        return userId != null ? new StompPrincipal(String.valueOf(userId)) : null;
    }
}
