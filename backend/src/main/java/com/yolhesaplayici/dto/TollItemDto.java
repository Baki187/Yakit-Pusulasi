package com.yolhesaplayici.dto;

import java.math.BigDecimal;

/** Geçiş ücreti kalemi; geçiş ücreti modülü doldurur. */
public record TollItemDto(
    String name,
    /** 'BRIDGE' | 'HIGHWAY' */
    String type,
    BigDecimal amountTl,
    boolean estimated
) {}
