package com.yolhesaplayici.service;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

import java.math.BigDecimal;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class Co2EstimatorTest {

    private final Co2Estimator estimator = new Co2Estimator();

    @ParameterizedTest
    @CsvSource({"petrol,10,23.10", "diesel,10,26.80", "lpg,10,16.60", "electric,50,0.00", "petrol,1.5,3.47"})
    void multipliesAmountByFuelFactor(String fuel, BigDecimal amount, BigDecimal expected) {
        assertEquals(expected, estimator.estimateKg(fuel, amount));
    }

    @Test
    void unknownFuelIsRejected() {
        assertThrows(IllegalArgumentException.class, () -> estimator.estimateKg("kerosene", BigDecimal.ONE));
    }
}
