package com.yolhesaplayici.service;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Bir yakıt türünün fiyatı gerçekten değişti (aynı fiyatın teyidi olay üretmez). Transaction içinde yayınlanır;
 * dinleyiciler {@code @TransactionalEventListener(phase = AFTER_COMMIT)} kullanır.
 */
public record FuelPriceChangedEvent(
    String fuelType,
    BigDecimal oldPrice,
    BigDecimal newPrice,
    LocalDateTime changedAt
) {}
