package com.yolhesaplayici.dto;

import com.yolhesaplayici.service.ConsumptionResolver;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.Positive;

import java.math.BigDecimal;

public record SuggestedConsumptionDto(
    @Positive(message = "Şehir içi tüketim 0'dan büyük olmalıdır")
    @DecimalMax(value = "60", message = "Şehir içi tüketim en fazla 60 olabilir")
    BigDecimal cityL100km,

    @Positive(message = "Otoyol tüketimi 0'dan büyük olmalıdır")
    @DecimalMax(value = "60", message = "Otoyol tüketimi en fazla 60 olabilir")
    BigDecimal highwayL100km,

    @Positive(message = "Elektrik tüketimi 0'dan büyük olmalıdır")
    @DecimalMax(value = "60", message = "Elektrik tüketimi en fazla 60 olabilir")
    BigDecimal electricKwh100km
) {
    public SuggestedConsumptionDto {
        cityL100km = ConsumptionResolver.round(cityL100km);
        highwayL100km = ConsumptionResolver.round(highwayL100km);
        electricKwh100km = ConsumptionResolver.round(electricKwh100km);
    }
}
