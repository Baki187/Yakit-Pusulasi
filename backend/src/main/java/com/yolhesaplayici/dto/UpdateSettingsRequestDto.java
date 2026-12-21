package com.yolhesaplayici.dto;

import jakarta.validation.constraints.Pattern;

/** Gönderilmeyen (null) alan değişmez. */
public record UpdateSettingsRequestDto(
    @Pattern(regexp = "tr|en", message = "Dil 'tr' veya 'en' olmalıdır")
    String preferredLanguage,

    @Pattern(regexp = "1m|3m|12m|unlimited", message = "Saklama süresi '1m', '3m', '12m' veya 'unlimited' olmalıdır")
    String routeRetention
) {}
