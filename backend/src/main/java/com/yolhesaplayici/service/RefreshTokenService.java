package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.RefreshToken;
import com.yolhesaplayici.exception.RefreshTokenInvalidException;
import com.yolhesaplayici.repository.RefreshTokenRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.HexFormat;
import java.util.Optional;

/** Yenileme token'larını üretir, döndürür (rotation) ve iptal eder. Yalnızca özet saklanır. */
@Service
public class RefreshTokenService {

    private static final int TOKEN_BYTES = 32;

    private final RefreshTokenRepository refreshTokenRepository;
    private final AuditService auditService;
    private final long refreshTtlDays;
    private final SecureRandom secureRandom = new SecureRandom();

    public RefreshTokenService(RefreshTokenRepository refreshTokenRepository,
                               AuditService auditService,
                               @Value("${jwt.refresh-ttl-days}") long refreshTtlDays) {
        this.refreshTokenRepository = refreshTokenRepository;
        this.auditService = auditService;
        this.refreshTtlDays = refreshTtlDays;
    }

    /** Yenileme sonucu: token'ın sahibi ve yeni düz token */
    public record RotatedToken(Long userId, String refreshToken) {}

    /** Yeni token üretir; düz değer yalnızca burada döner, veritabanına özeti yazılır. */
    @Transactional
    public String issue(Long userId) {
        byte[] bytes = new byte[TOKEN_BYTES];
        secureRandom.nextBytes(bytes);
        String rawToken = Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);

        RefreshToken token = new RefreshToken();
        token.setUserId(userId);
        token.setTokenHash(hash(rawToken));
        token.setExpiresAt(LocalDateTime.now().plusDays(refreshTtlDays));
        refreshTokenRepository.save(token);
        return rawToken;
    }

    /**
     * Eski token'ı iptal eder, yenisini üretir. İptal edilmiş token'ın yeniden kullanımı çalıntı
     * sayılır: kullanıcının tüm token'ları iptal edilir. {@code noRollbackFor} bu iptalin,
     * istisnayla birlikte geri alınmasını önler.
     */
    @Transactional(noRollbackFor = RefreshTokenInvalidException.class)
    public RotatedToken rotate(String rawToken) {
        RefreshToken token = refreshTokenRepository.findByTokenHash(hash(rawToken))
                .orElseThrow(RefreshTokenInvalidException::new);
        Long userId = token.getUserId();

        if (token.getRevokedAt() != null) {
            revokeAll(userId);
            auditService.record(AuditActions.TOKEN_REUSE_DETECTED, null, userId);
            throw new RefreshTokenInvalidException();
        }
        LocalDateTime now = LocalDateTime.now();
        if (!token.getExpiresAt().isAfter(now)) {
            throw new RefreshTokenInvalidException();
        }

        token.setRevokedAt(now);
        refreshTokenRepository.save(token);
        return new RotatedToken(userId, issue(userId));
    }

    /** Token'ı iptal eder ve sahibini döndürür; token yoksa sessizce boş döner. */
    @Transactional
    public Optional<Long> revoke(String rawToken) {
        return refreshTokenRepository.findByTokenHash(hash(rawToken)).map(token -> {
            if (token.getRevokedAt() == null) {
                token.setRevokedAt(LocalDateTime.now());
                refreshTokenRepository.save(token);
            }
            return token.getUserId();
        });
    }

    @Transactional
    public void revokeAll(Long userId) {
        refreshTokenRepository.revokeAllForUser(userId, LocalDateTime.now());
    }

    private static String hash(String rawToken) {
        try {
            byte[] digest = MessageDigest.getInstance("SHA-256").digest(rawToken.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(digest);
        } catch (NoSuchAlgorithmException ex) {
            throw new IllegalStateException("SHA-256 desteklenmiyor", ex);
        }
    }
}
