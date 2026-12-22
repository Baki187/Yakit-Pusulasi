package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.MaintenanceResultDto;
import com.yolhesaplayici.repository.AuditLogRepository;
import com.yolhesaplayici.repository.NotificationRepository;
import com.yolhesaplayici.repository.RefreshTokenRepository;
import com.yolhesaplayici.repository.RouteCalculationRepository;
import com.yolhesaplayici.repository.SavedRouteRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.LocalDateTime;

/** Günlük temizlik. Tekrar çalıştırmak güvenlidir: silinecek satır kalmadıysa sayılar 0 olur. */
@Slf4j
@Service
@RequiredArgsConstructor
public class MaintenanceService {

    private static final int REVOKED_TOKEN_RETENTION_DAYS = 30;
    private static final int NOTIFICATION_RETENTION_DAYS = 90;
    private static final int AUDIT_RETENTION_MONTHS = 12;

    private final SavedRouteRepository savedRouteRepository;
    private final RefreshTokenRepository refreshTokenRepository;
    private final NotificationRepository notificationRepository;
    private final RouteCalculationRepository routeCalculationRepository;
    private final AuditLogRepository auditLogRepository;
    private final AppSettingsService appSettingsService;
    private final Clock clock;

    /**
     * Süresi dolan rotaları, geçersiz yenileme token'larını, eski bildirimleri, eski hesaplama istatistiklerini ve
     * eski denetim kayıtlarını siler.
     * Her silme kendi işleminde (transaction) yapılır: sonraki adımın hatası öncekini geri almaz.
     */
    @Scheduled(cron = "0 30 3 * * *", zone = "Europe/Istanbul")
    public MaintenanceResultDto runCleanup() {
        LocalDateTime now = LocalDateTime.now(clock);
        int routes = savedRouteRepository.deleteExpired(now);
        int tokens = refreshTokenRepository.deleteStale(now, now.minusDays(REVOKED_TOKEN_RETENTION_DAYS));
        int notifications = notificationRepository.deleteCreatedBefore(now.minusDays(NOTIFICATION_RETENTION_DAYS));
        int calculations = routeCalculationRepository.deleteCreatedBefore(
                now.minusMonths(appSettingsService.get(AppSettingKey.STATS_RETENTION_MONTHS)));
        int auditLogs = auditLogRepository.deleteCreatedBefore(now.minusMonths(AUDIT_RETENTION_MONTHS));
        log.info("Bakım tamamlandı: {} rota, {} yenileme token'ı, {} bildirim, {} istatistik, "
                        + "{} denetim kaydı silindi", routes, tokens, notifications, calculations, auditLogs);
        return new MaintenanceResultDto(routes, tokens, notifications, calculations, auditLogs, now);
    }
}
