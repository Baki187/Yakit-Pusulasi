package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

public record TollPointDto(
    String name,
    /** 'bridge' | 'tunnel' */
    String type,
    BigDecimal priceTl,
    LocalDate tariffDate
) {}
