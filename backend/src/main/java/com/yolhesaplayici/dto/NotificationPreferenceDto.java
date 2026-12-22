package com.yolhesaplayici.dto;

import jakarta.validation.constraints.NotNull;

public record NotificationPreferenceDto(
    @NotNull(message = "Yakıt fiyatı bildirimi tercihi zorunludur")
    Boolean fuelPriceAlerts
) {}
