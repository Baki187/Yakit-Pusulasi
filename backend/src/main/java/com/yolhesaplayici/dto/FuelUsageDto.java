package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Yolculuğun toplam yakıtı. {@code electricKwh}, {@code petrolL} ve {@code petrolPriceUsed} yalnızca PHEV
 * elektrik modunda doludur; bu modda {@code amount} elektrik miktarıdır (kWh).
 */
public record FuelUsageDto(
    String activeFuelType,
    BigDecimal amount,
    /** 'L' | 'kWh' */
    String unit,
    BigDecimal electricKwh,
    BigDecimal petrolL,
    BigDecimal priceUsed,
    /** 'custom' | 'national' */
    String priceSource,
    /** Özel fiyatta null */
    LocalDateTime priceUpdatedAt,
    boolean priceStale,
    BigDecimal petrolPriceUsed
) {}
