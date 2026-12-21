package com.yolhesaplayici.dto;

import java.math.BigDecimal;

/** Kullanıcı aracının donanımı: {@link TrimDetailResponseDto} alanları, marka ve model adı */
public record TrimResponseDto(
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
    Boolean verified,
    String modelName,
    String brandName
) {}
