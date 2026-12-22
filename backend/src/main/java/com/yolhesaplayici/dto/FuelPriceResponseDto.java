package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public record FuelPriceResponseDto(
    String fuelType,
    BigDecimal priceTl,
    /** 'L' | 'kWh' */
    String unit,
    LocalDateTime updatedAt,
    /** true ise fiyat ayardaki gün sayısından eski: kullanıcı uyarılmalı */
    boolean stale
) {}
