package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

/** Bir bacaktaki geçiş ücreti; aynı geçiş gidiş ve dönüşte ayrı kalemdir. */
public record TollItemDto(
    String name,
    /** 'BRIDGE' | 'TUNNEL' | 'HIGHWAY' */
    String type,
    BigDecimal amountTl,
    boolean estimated,
    /** 'OUTBOUND' | 'RETURN' */
    String direction,
    /** Otoyolda gidilen mesafe; köprü ve tünelde null */
    BigDecimal distanceKm,
    LocalDate tariffDate
) {}
