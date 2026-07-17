package com.g4.rentbe.security;

import com.g4.rentbe.common.exception.ApiException;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Date;

/**
 * Sinh/doc 2 loai token:
 * - ACCESS: token dang nhap day du, dung cho moi API sau khi xac thuc OTP thanh cong.
 * - PENDING: token ngan han gan voi 1 user cu the, phat sau buoc dang ky/dang nhap
 *   (truoc khi xac thuc OTP), de tranh truong hop user A nhap SDT cua user B ma
 *   van xac thuc duoc OTP cua B (xem H5).
 */
@Service
public class JwtService {

    private static final String CLAIM_TYPE = "typ";
    private static final String TYPE_ACCESS = "ACCESS";
    private static final String TYPE_PENDING = "PENDING";

    private final SecretKey key;
    private final long accessExpirationMs;

    public JwtService(@Value("${app.jwt.secret}") String secret,
                       @Value("${app.jwt.expiration-ms}") long accessExpirationMs) {
        this.key = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
        this.accessExpirationMs = accessExpirationMs;
    }

    public String generateAccessToken(Long userId) {
        return buildToken(userId, TYPE_ACCESS, accessExpirationMs);
    }

    public String generatePendingToken(Long userId, long expirationMs) {
        return buildToken(userId, TYPE_PENDING, expirationMs);
    }

    private String buildToken(Long userId, String type, long expirationMs) {
        Instant now = Instant.now();
        return Jwts.builder()
                .subject(String.valueOf(userId))
                .claim(CLAIM_TYPE, type)
                .issuedAt(Date.from(now))
                .expiration(Date.from(now.plusMillis(expirationMs)))
                .signWith(key)
                .compact();
    }

    public Long parseAccessToken(String token) {
        return parseUserId(token, TYPE_ACCESS);
    }

    public Long parsePendingToken(String token) {
        return parseUserId(token, TYPE_PENDING);
    }

    private Long parseUserId(String token, String expectedType) {
        Claims claims;
        try {
            claims = Jwts.parser().verifyWith(key).build().parseSignedClaims(token).getPayload();
        } catch (JwtException | IllegalArgumentException e) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "Token không hợp lệ hoặc đã hết hạn");
        }
        if (!expectedType.equals(claims.get(CLAIM_TYPE, String.class))) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "Token không đúng loại");
        }
        return Long.valueOf(claims.getSubject());
    }
}
