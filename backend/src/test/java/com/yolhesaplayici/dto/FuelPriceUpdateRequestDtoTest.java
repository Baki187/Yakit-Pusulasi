package com.yolhesaplayici.dto;

import jakarta.validation.Validation;
import jakarta.validation.Validator;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;

import java.math.BigDecimal;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.assertEquals;

class FuelPriceUpdateRequestDtoTest {

    private static final Validator VALIDATOR = Validation.buildDefaultValidatorFactory().getValidator();

    @ParameterizedTest
    @ValueSource(strings = {"0.001", "52.45", "1000", "1E+2"})
    void validPriceIsAccepted(String price) {
        assertEquals(Set.of(), invalidFields(item("petrol", price)));
    }

    @ParameterizedTest
    @CsvSource({"petrol,0", "petrol,-1", "petrol,1000.001", "petrol,50.1234", "petrol,", "petrol,1E+999999999"})
    void invalidPriceIsRejected(String fuelType, String price) {
        assertEquals(Set.of("items[0].priceTl"), invalidFields(item(fuelType, price)));
    }

    @Test
    void unknownFuelTypeIsRejected() {
        assertEquals(Set.of("items[0].fuelType"), invalidFields(item("kerosene", "50")));
        assertEquals(Set.of("items[0].fuelType"), invalidFields(item(null, "50")));
    }

    @Test
    void repeatedFuelTypeIsRejected() {
        assertEquals(Set.of("items"), invalidFields(item("petrol", "50"), item("lpg", "20"), item("petrol", "51")));
    }

    @Test
    void itemCountIsLimited() {
        assertEquals(Set.of(), invalidFields(item("petrol", "50"), item("diesel", "50"), item("lpg", "20"),
                item("electric", "5")));
        assertEquals(Set.of("items"), invalidFields());
        assertEquals(Set.of("items"), invalidFields(item("petrol", "50"), item("diesel", "50"), item("lpg", "20"),
                item("electric", "5"), item("electric", "5")));
    }

    private static FuelPriceUpdateItemDto item(String fuelType, String price) {
        return new FuelPriceUpdateItemDto(fuelType, price == null ? null : new BigDecimal(price));
    }

    private static Set<String> invalidFields(FuelPriceUpdateItemDto... items) {
        return VALIDATOR.validate(new FuelPriceUpdateRequestDto(List.of(items))).stream()
                .map(violation -> violation.getPropertyPath().toString())
                .collect(Collectors.toSet());
    }
}
