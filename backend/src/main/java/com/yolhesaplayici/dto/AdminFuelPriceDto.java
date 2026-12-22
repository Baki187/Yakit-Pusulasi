package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** Yönetici görünümü. {@code updatedBy}, otomatik güncellemede veya hesap silindiyse null'dır. */
public record AdminFuelPriceDto(
    String fuelType,
    BigDecimal priceTl,
    /** 'L' | 'kWh' */
    String unit,
    LocalDateTime updatedAt,
    boolean stale,
    UserRef updatedBy
) {
    /** E-posta bilerek yoktur. */
    public record UserRef(Long id, String displayName) {}
}
