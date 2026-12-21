package com.yolhesaplayici.dto;

import java.math.BigDecimal;

public record TrimDetailResponseDto(
    Long id,
    String trimName,
    Integer year,
    Integer engineDisplacementCc,
    Integer enginePowerHp,
    String engineFuelType,
    BigDecimal consumptionCityL100km,
    BigDecimal consumptionHighwayL100km,
    Integer electricRangeKm,
    BigDecimal consumptionElectricKwh100km, // yalnızca PHEV
    Integer co2GKm,
    String dataSource,
    Boolean verified
) {}
