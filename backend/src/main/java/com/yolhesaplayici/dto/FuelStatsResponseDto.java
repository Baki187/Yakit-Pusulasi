package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.util.List;

public record FuelStatsResponseDto(
    Long userVehicleId,
    String activeFuelType,
    /** 'L' | 'kWh' */
    String unit,
    /** 100 km'deki gerçek tüketim; veri yetersizse null */
    BigDecimal realConsumption,
    int intervalCount,
    int intervalDistanceKm,
    /** Aracın tüketim verisi yoksa null */
    BigDecimal effectiveCombinedConsumption,
    /** Gerçek tüketimin etkin tüketimden farkı (%); artı değer daha çok yaktığını gösterir */
    BigDecimal differencePercent,
    boolean suggestApply,
    /** Eskiden yeniye, içinde bulunulan ay sonda */
    List<MonthlyFuelSummaryDto> monthly
) {}
