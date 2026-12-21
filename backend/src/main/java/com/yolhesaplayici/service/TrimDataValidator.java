package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.TrimRequestDto;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.time.Year;

/** Donanım verisi kuralları; katalog yönetimi ve öneri onayı için ortaktır. */
@Component
public class TrimDataValidator {

    private static final BigDecimal MAX_CONSUMPTION = BigDecimal.valueOf(60);
    private static final int MIN_YEAR = 1950;

    /** İlk ihlalde, alan adını içeren IllegalArgumentException fırlatır. */
    public void validate(TrimRequestDto trim) {
        requireFieldsOf(trim);

        checkConsumption("consumptionCityL100km", trim.consumptionCityL100km());
        checkConsumption("consumptionHighwayL100km", trim.consumptionHighwayL100km());
        checkConsumption("consumptionElectricKwh100km", trim.consumptionElectricKwh100km());
        checkRange("electricRangeKm", trim.electricRangeKm(), 1, 1500);
        checkRange("enginePowerHp", trim.enginePowerHp(), 1, 2000);
        checkRange("engineDisplacementCc", trim.engineDisplacementCc(), 1, 10000);
        checkRange("co2GKm", trim.co2GKm(), 0, 1000);
        checkYear("year", trim.year());
    }

    /** Modelin üretim yılları; bitiş yılı null ise model hâlâ üretimdedir. */
    public void validateModelYears(Integer startYear, Integer endYear) {
        checkYear("startYear", startYear);
        checkYear("endYear", endYear);
        if (startYear != null && endYear != null && startYear > endYear) {
            throw new IllegalArgumentException("startYear: başlangıç yılı bitiş yılından büyük olamaz");
        }
    }

    private static void requireFieldsOf(TrimRequestDto trim) {
        String fuelType = trim.engineFuelType() == null ? "" : trim.engineFuelType();
        switch (fuelType) {
            case "petrol", "diesel", "hev" -> requireCityAndHighway(trim);
            case "electric" -> {
                requireCityAndHighway(trim);
                require("electricRangeKm", trim.electricRangeKm(), fuelType);
            }
            case "phev" -> {
                requireCityAndHighway(trim);
                require("consumptionElectricKwh100km", trim.consumptionElectricKwh100km(), fuelType);
                require("electricRangeKm", trim.electricRangeKm(), fuelType);
            }
            default -> throw new IllegalArgumentException(
                    "engineFuelType: 'diesel', 'petrol', 'electric', 'phev' veya 'hev' olmalıdır");
        }
    }

    private static void requireCityAndHighway(TrimRequestDto trim) {
        require("consumptionCityL100km", trim.consumptionCityL100km(), trim.engineFuelType());
        require("consumptionHighwayL100km", trim.consumptionHighwayL100km(), trim.engineFuelType());
    }

    private static void require(String field, Object value, String fuelType) {
        if (value == null) {
            throw new IllegalArgumentException(field + ": '" + fuelType + "' yakıt türü için zorunludur");
        }
    }

    private static void checkConsumption(String field, BigDecimal value) {
        if (value != null && (value.signum() <= 0 || value.compareTo(MAX_CONSUMPTION) > 0)) {
            throw new IllegalArgumentException(field + ": 0'dan büyük, en fazla " + MAX_CONSUMPTION + " olmalıdır");
        }
    }

    private static void checkYear(String field, Integer value) {
        checkRange(field, value, MIN_YEAR, Year.now().getValue() + 1);
    }

    private static void checkRange(String field, Integer value, int min, int max) {
        if (value != null && (value < min || value > max)) {
            throw new IllegalArgumentException(field + ": " + min + "-" + max + " arasında olmalıdır");
        }
    }
}
