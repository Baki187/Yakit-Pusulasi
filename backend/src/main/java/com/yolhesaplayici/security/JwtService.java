package com.yolhesaplayici.security;

import io.jsonwebtoken.ExpiredJwtException;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;

import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Date;

/**
 * Erişim token'ı (JWT, HS256) üretir ve doğrular.
 * Token yalnızca kullanıcı kimliğini taşır; rol ve yetki yazılmaz.
 */
public class JwtService {

    private static final int MIN_SECRET_BYTES = 32;

    private final SecretKey key;
    private final Duration accessTtl;
    private final Clock clock;

    public JwtService(String secret, long accessTtlMinutes, Clock clock) {
        byte[] secretBytes = secret.getBytes(StandardCharsets.UTF_8);
        if (secretBytes.length < MIN_SECRET_BYTES) {
            throw new IllegalStateException("JWT_SECRET en az " + MIN_SECRET_BYTES + " bayt olmalıdır");
        }
        this.key = new SecretKeySpec(secretBytes, "HmacSHA256");
        this.accessTtl = Duration.ofMinutes(accessTtlMinutes);
        this.clock = clock;
    }

    public String generateAccessToken(Long userId) {
        Instant now = clock.instant();
        return Jwts.builder()
                .subject(userId.toString())
                .issuedAt(Date.from(now))
                .expiration(Date.from(now.plus(accessTtl)))
                .signWith(key, Jwts.SIG.HS256)
                .compact();
    }

    /** Token'ı doğrular ve kullanıcı id'sini döndürür. */
    public Long parse(String token) {
        try {
            String subject = Jwts.parser()
                    .verifyWith(key)
                    .clock(() -> Date.from(clock.instant()))
                    .build()
                    .parseSignedClaims(token)
                    .getPayload()
                    .getSubject();
            return Long.valueOf(subject);
        } catch (ExpiredJwtException ex) {
            throw new TokenExpiredAuthException();
        } catch (JwtException | IllegalArgumentException ex) {
            throw new InvalidTokenAuthException();
        }
    }
}
