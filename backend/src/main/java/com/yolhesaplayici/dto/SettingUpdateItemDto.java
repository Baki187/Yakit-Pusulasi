package com.yolhesaplayici.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;

public record SettingUpdateItemDto(
    @NotBlank(message = "Ayar anahtarı zorunludur")
    String key,

    /** Tam sayı olmalıdır. Integer olsaydı 5.5 sessizce 5'e çevrilirdi; serviste reddedilir. */
    @NotNull(message = "Ayar değeri zorunludur")
    BigDecimal value
) {}
