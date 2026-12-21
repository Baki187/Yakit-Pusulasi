package com.yolhesaplayici.service;

import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

import java.util.List;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class FuelTypeValidatorTest {

    private static final List<String> ACTIVE_FUELS = List.of("diesel", "petrol", "lpg", "electric", "hev", "");

    private final FuelTypeValidator validator = new FuelTypeValidator();

    /** İzin verilen eşleşmeler geçer; aynı motor için geri kalan her değer reddedilir. */
    @ParameterizedTest
    @CsvSource({
            "diesel,   diesel",
            "petrol,   petrol lpg",
            "electric, electric",
            "phev,     petrol electric",
            "hev,      petrol",
            "bilinmeyen, ''"
    })
    void onlyListedFuelsAreAllowed(String engineFuelType, String allowed) {
        Set<String> allowedFuels = allowed.isEmpty() ? Set.of() : Set.of(allowed.split(" "));

        assertEquals(allowedFuels, validator.getAllowedFuels(engineFuelType));
        for (String fuel : ACTIVE_FUELS) {
            if (allowedFuels.contains(fuel)) {
                assertDoesNotThrow(() -> validator.validate(engineFuelType, fuel), fuel);
            } else {
                assertThrows(IllegalArgumentException.class, () -> validator.validate(engineFuelType, fuel), fuel);
            }
        }
    }
}
