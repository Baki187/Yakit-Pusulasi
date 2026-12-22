package com.yolhesaplayici.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.List;

@DistinctFuelTypes
public record FuelPriceUpdateRequestDto(
    @NotNull(message = "Fiyat listesi zorunludur")
    @Size(min = 1, max = 4, message = "1-4 yakıt fiyatı gönderilmelidir")
    List<@NotNull(message = "Fiyat satırı boş olamaz") @Valid FuelPriceUpdateItemDto> items
) {}
