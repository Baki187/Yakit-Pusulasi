package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

public record TollRoadDto(
    String name,
    BigDecimal fullPriceTl,
    BigDecimal lengthKm,
    LocalDate tariffDate
) {}
