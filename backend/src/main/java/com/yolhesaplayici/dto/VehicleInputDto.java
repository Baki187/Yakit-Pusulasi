package com.yolhesaplayici.dto;

import com.yolhesaplayici.service.ConsumptionResolver;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.Positive;

import java.math.BigDecimal;

@ValidVehicleInput
public record VehicleInputDto(
    Long userVehicleId,

    Long trimId,

    String activeFuelType,

    @Positive(message = "Özel yakıt fiyatı 0'dan büyük olmalıdır")
    @DecimalMax(value = "1000", message = "Özel yakıt fiyatı en fazla 1000 olabilir")
    BigDecimal customFuelPrice
) {
    /** Doğrulamadan önce iki ondalığa yuvarlanır; 0'a yuvarlanan değer böylece reddedilir. */
    public VehicleInputDto {
        customFuelPrice = ConsumptionResolver.round(customFuelPrice);
    }
}
