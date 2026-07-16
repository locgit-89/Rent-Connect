package com.g4.rentbe.security;

import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.server.ServerHttpRequest;
import org.springframework.http.server.ServerHttpResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.WebSocketHandler;
import org.springframework.web.socket.server.HandshakeInterceptor;

import java.util.List;
import java.util.Map;

/**
 * Xac thuc JWT ngay tai buoc bat tay WebSocket (HTTP Upgrade), truoc khi
 * WebSocketSession duoc tao. FE (stomp_dart_client tren dart:io) gui header
 * "Authorization: Bearer <token>" thang trong request bat tay nay qua
 * webSocketConnectHeaders (xem fe/lib/core/ws_client.dart).
 *
 * Day la noi DUY NHAT gan duoc Principal cho ca phien WebSocket:
 * StompSubProtocolHandler doc Principal tu session.getPrincipal() cho MOI
 * frame STOMP gui sau do (SEND, SUBSCRIBE...), khong the gan lai qua
 * ChannelInterceptor tren tung frame rieng le - da xac nhan bang test thuc te
 * (gui /app/chat.send qua STOMP CONNECT hop le van nem
 * NullPointerException: principal null, khien tin nhan giua nguoi dung
 * khong bao gio duoc luu, chi tin nhan he thong - vi SystemMessageService
 * goi truc tiep tu Java, khong di qua STOMP - moi hoat dong dung).
 */
@Component
@RequiredArgsConstructor
public class JwtHandshakeInterceptor implements HandshakeInterceptor {

    public static final String ATTR_USER_ID = "userId";

    private final JwtService jwtService;

    @Override
    public boolean beforeHandshake(ServerHttpRequest request, ServerHttpResponse response,
                                    WebSocketHandler wsHandler, Map<String, Object> attributes) {
        List<String> authHeaders = request.getHeaders().get("Authorization");
        String token = authHeaders == null || authHeaders.isEmpty() ? null : authHeaders.get(0);
        if (token == null || !token.startsWith("Bearer ")) {
            response.setStatusCode(HttpStatus.UNAUTHORIZED);
            return false;
        }
        try {
            Long userId = jwtService.parseAccessToken(token.substring("Bearer ".length()));
            attributes.put(ATTR_USER_ID, userId);
            return true;
        } catch (Exception e) {
            response.setStatusCode(HttpStatus.UNAUTHORIZED);
            return false;
        }
    }

    @Override
    public void afterHandshake(ServerHttpRequest request, ServerHttpResponse response,
                                WebSocketHandler wsHandler, Exception exception) {
        // khong can lam gi them
    }
}
