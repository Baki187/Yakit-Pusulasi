package com.yolhesaplayici.dto;

import java.util.List;

public record AdminFuelPricesResponseDto(
    List<AdminFuelPriceDto> prices,
    /** Otomatik fiyat kaynağının anahtarı tanımlı mı */
    boolean autoSyncEnabled,
    int maxAgeDays
) {}
