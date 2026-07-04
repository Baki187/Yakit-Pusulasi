package com.yolhesaplayici.service;

import org.springframework.stereotype.Component;

import java.util.Map;
import java.util.Set;

/**
 * Yakıt türü kısıt kuralları.
 * engine_fuel_type (fabrika) → izin verilen active_fuel_type listesi.
 *
 * diesel  → [diesel]
 * petrol  → [petrol, lpg]
 * electric→ [electric]
 * phev    → [petrol, electric]   (plug-in hybrid, şarj edilebilir)
 * hev     → [petrol]             (self-charging, dışarıdan şarj yok)
 */
@Component
public class FuelTypeValidator {

    private static final Map<String, Set<String>> ALLOWED_FUELS = Map.of(
            "diesel",   Set.of("diesel"),
            "petrol",   Set.of("petrol", "lpg"),
            "electric", Set.of("electric"),
            "phev",     Set.of("petrol", "electric"),
            "hev",      Set.of("petrol")
    );

    /**
     * @param engineFuelType  Araç fabrika çıkışı motor tipi
     * @param activeFuelType  Kullanıcının seçtiği aktif yakıt türü
     * @return true → geçerli, false → geçersiz kombinasyon
     */
    public boolean isValid(String engineFuelType, String activeFuelType) {
        Set<String> allowed = ALLOWED_FUELS.get(engineFuelType);
        if (allowed == null) return false;
        return allowed.contains(activeFuelType);
    }

    /**
     * Geçersizse IllegalArgumentException fırlatır.
     */
    public void validate(String engineFuelType, String activeFuelType) {
        if (!isValid(engineFuelType, activeFuelType)) {
            throw new IllegalArgumentException(
                    String.format("'%s' motor tipine sahip araç için '%s' yakıt türü seçilemez.",
                            engineFuelType, activeFuelType)
            );
        }
    }

    /**
     * Verilen engine_fuel_type için izin verilen yakıt türlerini döner.
     * Flutter UI'da dropdown seçeneklerini doldurmak için kullanılabilir.
     */
    public Set<String> getAllowedFuels(String engineFuelType) {
        return ALLOWED_FUELS.getOrDefault(engineFuelType, Set.of());
    }
}
