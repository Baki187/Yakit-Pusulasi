package com.yolhesaplayici.security;

import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertThrowsExactly;

class JwtServiceTest {

    private static final String SECRET = "x".repeat(32);
    private static final Instant NOW = Instant.parse("2026-01-01T12:00:00Z");

    private final JwtService service = serviceAt(SECRET, NOW);

    @Test
    void validTokenReturnsUserId() {
        assertEquals(42L, service.parse(service.generateAccessToken(42L)));
    }

    @Test
    void tokenExpiresAfterTtl() {
        String token = service.generateAccessToken(42L);

        assertEquals(42L, serviceAt(SECRET, NOW.plus(Duration.ofMinutes(14))).parse(token));
        TokenExpiredAuthException ex = assertThrows(TokenExpiredAuthException.class,
                () -> serviceAt(SECRET, NOW.plus(Duration.ofMinutes(16))).parse(token));
        assertEquals("TOKEN_EXPIRED", ex.getErrorCode());
    }

    @Test
    void tokenSignedWithAnotherKeyIsInvalid() {
        String token = serviceAt("y".repeat(32), NOW).generateAccessToken(42L);

        InvalidTokenAuthException ex = assertThrowsExactly(InvalidTokenAuthException.class, () -> service.parse(token));
        assertEquals("UNAUTHORIZED", ex.getErrorCode());
    }

    @Test
    void tamperedSignatureIsInvalid() {
        String token = service.generateAccessToken(42L);
        int signatureStart = token.lastIndexOf('.') + 1;
        char replacement = token.charAt(signatureStart) == 'A' ? 'B' : 'A';
        String tampered = token.substring(0, signatureStart) + replacement + token.substring(signatureStart + 1);

        assertThrowsExactly(InvalidTokenAuthException.class, () -> service.parse(tampered));
    }

    @Test
    void randomTextIsInvalid() {
        assertThrowsExactly(InvalidTokenAuthException.class, () -> service.parse("rastgele-metin"));
        assertThrowsExactly(InvalidTokenAuthException.class, () -> service.parse(""));
    }

    @Test
    void shortSecretIsRejected() {
        assertThrows(IllegalStateException.class, () -> serviceAt("x".repeat(31), NOW));
    }

    private static JwtService serviceAt(String secret, Instant instant) {
        return new JwtService(secret, 15, Clock.fixed(instant, ZoneOffset.UTC));
    }
}
