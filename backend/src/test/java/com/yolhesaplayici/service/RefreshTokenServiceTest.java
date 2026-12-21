package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.RefreshToken;
import com.yolhesaplayici.exception.RefreshTokenInvalidException;
import com.yolhesaplayici.repository.RefreshTokenRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class RefreshTokenServiceTest {

    private static final Long USER_ID = 7L;

    @Mock
    private RefreshTokenRepository repository;
    @Mock
    private AuditService auditService;

    private RefreshTokenService service;

    @BeforeEach
    void setUp() {
        service = new RefreshTokenService(repository, auditService, 30);
    }

    @Test
    void issueStoresOnlyHash() {
        String raw = service.issue(USER_ID);

        ArgumentCaptor<RefreshToken> captor = ArgumentCaptor.forClass(RefreshToken.class);
        verify(repository).save(captor.capture());
        RefreshToken saved = captor.getValue();
        assertEquals(43, raw.length()); // 32 bayt, dolgusuz Base64 URL
        assertTrue(saved.getTokenHash().matches("[0-9a-f]{64}"));
        assertNotEquals(raw, saved.getTokenHash());
        assertEquals(USER_ID, saved.getUserId());
        assertNull(saved.getRevokedAt());
        assertTrue(saved.getExpiresAt().isAfter(LocalDateTime.now().plusDays(29)));
        assertTrue(saved.getExpiresAt().isBefore(LocalDateTime.now().plusDays(31)));
    }

    @Test
    void rotateRevokesOldAndReturnsNew() {
        RefreshToken old = token(LocalDateTime.now().plusDays(1), null);
        when(repository.findByTokenHash(anyString())).thenReturn(Optional.of(old));

        RefreshTokenService.RotatedToken rotated = service.rotate("eski");

        assertNotNull(old.getRevokedAt());
        assertEquals(USER_ID, rotated.userId());
        assertNotEquals("eski", rotated.refreshToken());
        ArgumentCaptor<RefreshToken> captor = ArgumentCaptor.forClass(RefreshToken.class);
        verify(repository, times(2)).save(captor.capture());
        List<RefreshToken> saved = captor.getAllValues();
        assertNull(saved.get(1).getRevokedAt());
        verify(repository, never()).revokeAllForUser(any(), any());
    }

    @Test
    void expiredTokenIsRejected() {
        when(repository.findByTokenHash(anyString()))
                .thenReturn(Optional.of(token(LocalDateTime.now().minusSeconds(1), null)));

        assertThrows(RefreshTokenInvalidException.class, () -> service.rotate("suresi-dolmus"));
        verify(repository, never()).save(any());
    }

    @Test
    void unknownTokenIsRejected() {
        when(repository.findByTokenHash(anyString())).thenReturn(Optional.empty());

        assertThrows(RefreshTokenInvalidException.class, () -> service.rotate("bilinmeyen"));
        verify(repository, never()).revokeAllForUser(any(), any());
    }

    @Test
    void reuseOfRevokedTokenRevokesAll() {
        when(repository.findByTokenHash(anyString()))
                .thenReturn(Optional.of(token(LocalDateTime.now().plusDays(1), LocalDateTime.now())));

        assertThrows(RefreshTokenInvalidException.class, () -> service.rotate("kullanilmis"));
        verify(repository).revokeAllForUser(eq(USER_ID), any());
        verify(repository, never()).save(any());
        verify(auditService).record("TOKEN_REUSE_DETECTED", null, USER_ID);
    }

    @Test
    void revokeIgnoresUnknownToken() {
        when(repository.findByTokenHash(anyString())).thenReturn(Optional.empty());

        assertDoesNotThrow(() -> service.revoke("bilinmeyen"));
        verify(repository, never()).save(any());
    }

    private static RefreshToken token(LocalDateTime expiresAt, LocalDateTime revokedAt) {
        RefreshToken token = new RefreshToken();
        token.setUserId(USER_ID);
        token.setTokenHash("ozet");
        token.setExpiresAt(expiresAt);
        token.setRevokedAt(revokedAt);
        return token;
    }
}
