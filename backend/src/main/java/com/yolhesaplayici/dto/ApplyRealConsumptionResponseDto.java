package com.yolhesaplayici.dto;

import java.math.BigDecimal;

public record ApplyRealConsumptionResponseDto(
    UserVehicleResponseDto vehicle,
    BigDecimal appliedAdjustmentPercent
) {}
