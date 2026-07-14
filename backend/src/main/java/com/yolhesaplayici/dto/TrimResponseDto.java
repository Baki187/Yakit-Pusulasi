package com.yolhesaplayici.dto;

import java.math.BigDecimal;

public record TrimResponseDto(
    Long id,
    String trimName,
    Integer year,
    String engineFuelType,
    BigDecimal consumptionCityL100km,
    BigDecimal consumptionHighwayL100km,
    String modelName,
    String brandName
) {}
