package com.yolhesaplayici.dto;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Positive;

import java.math.BigDecimal;

public record FuelPriceUpdateItemDto(
    @NotNull(message = "Yakıt türü zorunludur")
    @Pattern(regexp = "petrol|diesel|lpg|electric",
            message = "Yakıt türü 'petrol', 'diesel', 'lpg' veya 'electric' olmalıdır")
    String fuelType,

    @NotNull(message = "Fiyat zorunludur")
    @Positive(message = "Fiyat 0'dan büyük olmalıdır")
    @DecimalMax(value = "1000", message = "Fiyat en fazla 1000 olabilir")
    @Digits(integer = 4, fraction = 3, message = "Fiyat en fazla 3 ondalık basamak içerebilir")
    BigDecimal priceTl
) {}
