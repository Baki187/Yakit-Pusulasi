package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public record FuelPriceResponseDto(
    String fuelType,
    BigDecimal priceTl,
    /** 'L' | 'kWh' */
    String unit,
    LocalDateTime updatedAt,
    /** true ise fiyat fuel.price.max-age-days günden eski: kullanıcı uyarılmalı */
    boolean stale
) {}
