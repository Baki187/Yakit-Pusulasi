package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public record UserVehicleResponseDto(
    Long id,
    TrimResponseDto trim,
    String nickname,
    String activeFuelType,
    BigDecimal customFuelPrice,
    BigDecimal consumptionAdjustmentPercent,
    BigDecimal customConsumptionCityL100km,
    BigDecimal customConsumptionHighwayL100km,
    BigDecimal effectiveConsumptionCityL100km,
    BigDecimal effectiveConsumptionHighwayL100km,
    Boolean isPrimary,
    LocalDateTime createdAt
) {}
