package com.yolhesaplayici.dto;

import java.util.List;

/** Toplu kullanım sayıları; kişi bazında veri içermez */
public record AdminStatsDto(
    long totalUsers,
    long newUsersLast7Days,
    long blockedUsers,
    long pendingSuggestions,
    long calculationsToday,
    long calculationsInPeriod,
    int days,
    /** Bugün dahil son {@code days} gün, eskiden yeniye; hesaplaması olmayan gün 0 */
    List<DailyCountDto> dailyCalculations,
    List<TopVehicleDto> topVehicles
) {}
