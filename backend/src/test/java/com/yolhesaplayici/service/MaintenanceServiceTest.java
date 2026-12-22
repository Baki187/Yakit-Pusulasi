package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.MaintenanceResultDto;
import com.yolhesaplayici.repository.AuditLogRepository;
import com.yolhesaplayici.repository.NotificationRepository;
import com.yolhesaplayici.repository.RefreshTokenRepository;
import com.yolhesaplayici.repository.RouteCalculationRepository;
import com.yolhesaplayici.repository.SavedRouteRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.scheduling.annotation.Scheduled;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneOffset;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class MaintenanceServiceTest {

    private static final LocalDateTime NOW = LocalDateTime.of(2026, 3, 31, 3, 30);

    private final SavedRouteRepository routes = mock(SavedRouteRepository.class);
    private final RefreshTokenRepository tokens = mock(RefreshTokenRepository.class);
    private final NotificationRepository notifications = mock(NotificationRepository.class);
    private final RouteCalculationRepository calculations = mock(RouteCalculationRepository.class);
    private final AuditLogRepository auditLogs = mock(AuditLogRepository.class);
    private final AppSettingsService settings = mock(AppSettingsService.class);
    private final MaintenanceService service = new MaintenanceService(routes, tokens, notifications, calculations,
            auditLogs, settings, Clock.fixed(Instant.parse("2026-03-31T03:30:00Z"), ZoneOffset.UTC));

    @BeforeEach
    void setUp() {
        when(settings.get(AppSettingKey.STATS_RETENTION_MONTHS)).thenReturn(3);
    }

    @Test
    void cleanupRunsFiveStepsWithTheirOwnCutoffs() {
        when(routes.deleteExpired(NOW)).thenReturn(2);
        when(tokens.deleteStale(NOW, LocalDateTime.of(2026, 3, 1, 3, 30))).thenReturn(3);
        // Tam 90 günlük bildirim kalır, bundan eskisi silinir
        when(notifications.deleteCreatedBefore(LocalDateTime.of(2025, 12, 31, 3, 30))).thenReturn(5);
        when(calculations.deleteCreatedBefore(LocalDateTime.of(2025, 12, 31, 3, 30))).thenReturn(4); // ayardaki 3 ay
        when(auditLogs.deleteCreatedBefore(LocalDateTime.of(2025, 3, 31, 3, 30))).thenReturn(6); // 12 ay, sabit

        assertEquals(new MaintenanceResultDto(2, 3, 5, 4, 6, NOW), service.runCleanup());
    }

    @Test
    void cleanupWithNothingToDeleteReturnsZeros() {
        assertEquals(new MaintenanceResultDto(0, 0, 0, 0, 0, NOW), service.runCleanup());
    }

    @Test
    void cleanupIsScheduledDailyInTurkishTime() throws NoSuchMethodException {
        Scheduled scheduled = MaintenanceService.class.getMethod("runCleanup").getAnnotation(Scheduled.class);

        assertEquals("0 30 3 * * *", scheduled.cron());
        assertEquals("Europe/Istanbul", scheduled.zone());
    }
}
