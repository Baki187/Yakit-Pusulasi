package com.yolhesaplayici.dto;

import com.yolhesaplayici.service.ConsumptionResolver;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;

/** Yakıt türüne göre zorunlu alanları ve sayısal sınırları {@code TrimDataValidator} denetler. */
public record TrimRequestDto(
    @Size(max = 200, message = "Donanım adı en fazla 200 karakter olabilir")
    String trimName,

    Integer year,
    Integer engineDisplacementCc,
    Integer enginePowerHp,

    @NotBlank(message = "Motor yakıt türü boş olamaz")
    String engineFuelType,

    BigDecimal consumptionCityL100km,
    BigDecimal consumptionHighwayL100km,
    BigDecimal consumptionElectricKwh100km,
    Integer electricRangeKm,
    Integer co2GKm
) {
    public TrimRequestDto {
        consumptionCityL100km = ConsumptionResolver.round(consumptionCityL100km);
        consumptionHighwayL100km = ConsumptionResolver.round(consumptionHighwayL100km);
        consumptionElectricKwh100km = ConsumptionResolver.round(consumptionElectricKwh100km);
    }
}
