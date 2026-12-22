package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

public record FuelLogResponseDto(
    Long id,
    Long userVehicleId,
    LocalDate fueledAt,
    String fuelType,
    BigDecimal liters,
    /** 'L' | 'kWh' */
    String unit,
    BigDecimal totalCostTl,
    BigDecimal unitPriceTl,
    Integer odometerKm,
    Boolean isFullTank,
    LocalDateTime createdAt
) {}
