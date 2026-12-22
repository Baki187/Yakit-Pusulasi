package com.yolhesaplayici.service;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

import java.util.Arrays;
import java.util.Optional;

/** Uygulama ayarları: anahtar, varsayılan ve izin verilen aralık yalnızca burada tanımlıdır. Sıra, listeleme sırasıdır. */
@Getter
@RequiredArgsConstructor
public enum AppSettingKey {

    MAX_VEHICLES("max_vehicles_per_user", 5, 1, 20),
    /** Üst değer veritabanı kısıtıdır (saved_route_stops, route_calculations). */
    MAX_STOPS("max_route_stops", 8, 1, 8),
    FUEL_PRICE_AGE_DAYS("fuel_price_max_age_days", 7, 1, 90),
    STATS_RETENTION_MONTHS("calculation_stats_retention_months", 12, 1, 36);

    private final String key;
    private final int defaultValue;
    private final int min;
    private final int max;

    public static Optional<AppSettingKey> of(String key) {
        return Arrays.stream(values()).filter(setting -> setting.key.equals(key)).findFirst();
    }

    public boolean allows(int value) {
        return value >= min && value <= max;
    }
}
