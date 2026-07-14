package com.yolhesaplayici.dto;

import java.math.BigDecimal;

public record FuelPriceUpdateRequestDto(
    String fuelType,
    BigDecimal priceTl
) {}
