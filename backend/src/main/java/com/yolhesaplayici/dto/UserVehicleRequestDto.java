package com.yolhesaplayici.dto;

import com.yolhesaplayici.service.ConsumptionResolver;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;

public record UserVehicleRequestDto(
    @NotNull(message = "Trim ID boş olamaz")
    Long trimId,

    @Size(max = 100, message = "Takma ad en fazla 100 karakter olabilir")
    String nickname,

    @NotBlank(message = "Aktif yakıt türü boş olamaz")
    String activeFuelType,

    @Positive(message = "Özel yakıt fiyatı 0'dan büyük olmalıdır")
    @DecimalMax(value = "1000", message = "Özel yakıt fiyatı en fazla 1000 olabilir")
    BigDecimal customFuelPrice,

    @DecimalMin(value = "-50", message = "Tüketim farkı en az -50 olabilir")
    @DecimalMax(value = "100", message = "Tüketim farkı en fazla 100 olabilir")
    BigDecimal consumptionAdjustmentPercent,

    @Positive(message = "Şehir içi tüketim 0'dan büyük olmalıdır")
    @DecimalMax(value = "60", message = "Şehir içi tüketim en fazla 60 olabilir")
    BigDecimal customConsumptionCityL100km,

    @Positive(message = "Otoyol tüketimi 0'dan büyük olmalıdır")
    @DecimalMax(value = "60", message = "Otoyol tüketimi en fazla 60 olabilir")
    BigDecimal customConsumptionHighwayL100km
) {
    /** Doğrulamadan önce sütun ölçeğine yuvarlanır; 0'a yuvarlanan değer böylece reddedilir. */
    public UserVehicleRequestDto {
        customFuelPrice = ConsumptionResolver.round(customFuelPrice);
        consumptionAdjustmentPercent = ConsumptionResolver.round(consumptionAdjustmentPercent);
        customConsumptionCityL100km = ConsumptionResolver.round(customConsumptionCityL100km);
        customConsumptionHighwayL100km = ConsumptionResolver.round(customConsumptionHighwayL100km);
    }
}
