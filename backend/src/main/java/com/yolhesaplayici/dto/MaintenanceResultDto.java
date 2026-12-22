package com.yolhesaplayici.dto;

import java.time.LocalDateTime;

/** Bakım görevinde silinen satır sayıları */
public record MaintenanceResultDto(
    int deletedRoutes,
    int deletedRefreshTokens,
    int deletedNotifications,
    int deletedCalculations,
    LocalDateTime ranAt
) {}
