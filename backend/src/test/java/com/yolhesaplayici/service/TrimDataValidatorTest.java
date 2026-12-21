package com.yolhesaplayici.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.yolhesaplayici.dto.TrimRequestDto;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;

import java.time.Year;
import java.util.HashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class TrimDataValidatorTest {

    private static final int NEXT_YEAR = Year.now().getValue() + 1;

    private final TrimDataValidator validator = new TrimDataValidator();

    @ParameterizedTest
    @CsvSource({
            "petrol,   consumptionCityL100km consumptionHighwayL100km",
            "diesel,   consumptionCityL100km consumptionHighwayL100km",
            "hev,      consumptionCityL100km consumptionHighwayL100km",
            "electric, consumptionCityL100km consumptionHighwayL100km electricRangeKm",
            "phev,     consumptionCityL100km consumptionHighwayL100km electricRangeKm consumptionElectricKwh100km"
    })
    void requiredFieldsDependOnFuelType(String fuelType, String requiredFields) {
        Map<String, Object> complete = new HashMap<>(Map.of("engineFuelType", fuelType));
        for (String field : requiredFields.split(" ")) {
            complete.put(field, 10);
        }
        assertDoesNotThrow(() -> validator.validate(trim(complete)));

        for (String field : requiredFields.split(" ")) {
            Map<String, Object> incomplete = new HashMap<>(complete);
            incomplete.remove(field);
            assertRejected(field, incomplete);
        }
    }

    @ParameterizedTest
    @ValueSource(strings = {"lpg", "Petrol", ""})
    void unknownFuelTypeIsRejected(String fuelType) {
        assertRejected("engineFuelType", with("engineFuelType", fuelType));
    }

    @Test
    void missingFuelTypeIsRejected() {
        assertRejected("engineFuelType", with("engineFuelType", null));
    }

    @ParameterizedTest
    @CsvSource({
            "consumptionCityL100km,       0.01, 60,    0,  60.01",
            "consumptionHighwayL100km,    0.01, 60,    -1, 60.01",
            "consumptionElectricKwh100km, 0.01, 60,    0,  60.01",
            "electricRangeKm,             1,    1500,  0,  1501",
            "enginePowerHp,               1,    2000,  0,  2001",
            "engineDisplacementCc,        1,    10000, 0,  10001",
            "co2GKm,                      0,    1000,  -1, 1001"
    })
    void valuesOutsideLimitsAreRejected(String field, String min, String max, String below, String above) {
        assertDoesNotThrow(() -> validator.validate(trim(with(field, min))));
        assertDoesNotThrow(() -> validator.validate(trim(with(field, max))));
        assertRejected(field, with(field, below));
        assertRejected(field, with(field, above));
    }

    @Test
    void yearMustBeBetween1950AndNextYear() {
        assertDoesNotThrow(() -> validator.validate(trim(with("year", 1950))));
        assertDoesNotThrow(() -> validator.validate(trim(with("year", NEXT_YEAR))));
        assertRejected("year", with("year", 1949));
        assertRejected("year", with("year", NEXT_YEAR + 1));
    }

    @Test
    void modelStartYearCannotBeAfterEndYear() {
        assertDoesNotThrow(() -> validator.validateModelYears(null, null));
        assertDoesNotThrow(() -> validator.validateModelYears(2015, null));
        assertDoesNotThrow(() -> validator.validateModelYears(2015, 2015));
        assertThrows(IllegalArgumentException.class, () -> validator.validateModelYears(2016, 2015));
        assertThrows(IllegalArgumentException.class, () -> validator.validateModelYears(1949, null));
        assertThrows(IllegalArgumentException.class, () -> validator.validateModelYears(null, NEXT_YEAR + 1));
    }

    private void assertRejected(String field, Map<String, Object> values) {
        IllegalArgumentException exception =
                assertThrows(IllegalArgumentException.class, () -> validator.validate(trim(values)));
        assertTrue(exception.getMessage().startsWith(field + ":"), exception.getMessage());
    }

    /** Geçerli bir benzinli donanımın tek alanı değiştirilmiş hâli */
    private static Map<String, Object> with(String field, Object value) {
        Map<String, Object> values = new HashMap<>(Map.of("engineFuelType", "petrol",
                "consumptionCityL100km", 7, "consumptionHighwayL100km", 5));
        values.put(field, value);
        return values;
    }

    private static TrimRequestDto trim(Map<String, Object> values) {
        return new ObjectMapper().convertValue(values, TrimRequestDto.class);
    }
}
