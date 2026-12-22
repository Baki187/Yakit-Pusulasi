package com.yolhesaplayici.service;

import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Map;

/** Tahmini egzoz CO₂ salınımı. Elektriğin üretim kaynaklı salınımı hesaba katılmaz (egzozda 0). */
@Component
public class Co2Estimator {

    private static final Map<String, BigDecimal> KG_PER_LITER = Map.of(
            "petrol", new BigDecimal("2.31"),
            "diesel", new BigDecimal("2.68"),
            "lpg", new BigDecimal("1.66"),
            "electric", BigDecimal.ZERO);

    /** @param amount litre; elektrikte kWh (sonuç 0) */
    public BigDecimal estimateKg(String fuelType, BigDecimal amount) {
        BigDecimal factor = KG_PER_LITER.get(fuelType);
        if (factor == null) {
            throw new IllegalArgumentException("Bilinmeyen yakıt türü");
        }
        return amount.multiply(factor).setScale(2, RoundingMode.HALF_UP);
    }
}
