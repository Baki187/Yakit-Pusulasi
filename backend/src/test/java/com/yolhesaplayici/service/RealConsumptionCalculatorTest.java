package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.FuelLog;
import com.yolhesaplayici.service.ConsumptionResolver.EffectiveConsumption;
import com.yolhesaplayici.service.RealConsumptionCalculator.RealConsumption;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class RealConsumptionCalculatorTest {

    /** Birleşik 5,85 */
    private static final EffectiveConsumption FACTORY = consumption("6.80", "4.90");

    private final RealConsumptionCalculator calculator = new RealConsumptionCalculator();
    private long nextId = 1;

    @Test
    void twoFullTanksFormOneInterval() {
        RealConsumption result = calculator.calculate(List.of(full(10_000, "35"), full(10_600, "42")), "petrol");

        assertEquals(new RealConsumption(new BigDecimal("7.00"), 1, 600), result); // ilk deponun 35 L'si sayılmaz
    }

    @Test
    void partialFillIsAddedToInterval() {
        RealConsumption result = calculator.calculate(
                List.of(full(10_000, "35"), partial(10_300, "10"), full(10_600, "32")), "petrol");

        assertEquals(new RealConsumption(new BigDecimal("7.00"), 1, 600), result);
    }

    @Test
    void partialFillsOutsideIntervalsAreIgnored() {
        RealConsumption result = calculator.calculate(List.of(partial(9_800, "20"), full(10_000, "35"),
                full(10_600, "42"), partial(10_700, "15")), "petrol");

        assertEquals(new RealConsumption(new BigDecimal("7.00"), 1, 600), result);
    }

    @Test
    void threeFullTanksFormTwoIntervalsRegardlessOfInputOrder() {
        RealConsumption result = calculator.calculate(
                List.of(full(11_000, "25"), full(10_000, "35"), full(10_600, "42")), "petrol");

        assertEquals(new RealConsumption(new BigDecimal("6.70"), 2, 1000), result); // (42 + 25) / 1000
    }

    @Test
    void intervalShorterThan50KmIsSkipped() {
        // 49 km'lik aralığın 9 L'si ne o aralığa ne sonrakine yazılır
        RealConsumption result = calculator.calculate(
                List.of(full(10_000, "35"), full(10_049, "9"), full(10_649, "42")), "petrol");
        assertEquals(new RealConsumption(new BigDecimal("7.00"), 1, 600), result);

        RealConsumption exactly50 = calculator.calculate(
                List.of(full(10_000, "35"), full(10_050, "4"), full(10_100, "4")), "petrol");
        assertEquals(new RealConsumption(new BigDecimal("8.00"), 2, 100), exactly50);
    }

    @Test
    void onlyActiveFuelIsUsed() {
        List<FuelLog> logs = List.of(log("lpg", 10_000, "40", true), log("petrol", 10_100, "30", true),
                log("petrol", 10_200, "5", false), log("lpg", 10_500, "45", true));

        assertEquals(new RealConsumption(new BigDecimal("9.00"), 1, 500), calculator.calculate(logs, "lpg"));
        assertNull(calculator.calculate(logs, "petrol").per100Km());
    }

    @Test
    void insufficientDataGivesNull() {
        assertEquals(new RealConsumption(null, 0, 0), calculator.calculate(List.of(), "petrol"));
        assertNull(calculator.calculate(List.of(full(10_000, "35")), "petrol").per100Km());
        assertNull(calculator.calculate(List.of(full(10_000, "35"), partial(10_600, "42")), "petrol").per100Km());
        // Bir aralık var ama toplam 100 km'den az
        assertEquals(new RealConsumption(null, 1, 99),
                calculator.calculate(List.of(full(10_000, "35"), full(10_099, "7")), "petrol"));
    }

    @Test
    void combinedAppliesLpgFactorOnlyToFactoryBasedValues() {
        assertEquals(0, new BigDecimal("5.85").compareTo(calculator.combined(FACTORY, "petrol")));
        assertEquals(0, new BigDecimal("7.02").compareTo(calculator.combined(FACTORY, "lpg")));
        // Doğrudan girilen değer zaten LPG tüketimidir
        assertEquals(0, new BigDecimal("9").compareTo(calculator.combined(
                new EffectiveConsumption(BigDecimal.TEN, new BigDecimal("8"), true, true), "lpg")));
        assertNull(calculator.combined(new EffectiveConsumption(null, BigDecimal.TEN), "lpg"));
    }

    @Test
    void suggestsOnlyWhenDifferenceExceedsFivePercent() {
        assertEquals(new BigDecimal("19.66"),
                calculator.differencePercent(new BigDecimal("7.00"), new BigDecimal("5.85")));
        assertNull(calculator.differencePercent(null, new BigDecimal("5.85")));
        assertNull(calculator.differencePercent(new BigDecimal("7.00"), null));

        assertTrue(calculator.shouldSuggest(new BigDecimal("5.01")));
        assertTrue(calculator.shouldSuggest(new BigDecimal("-5.01")));
        assertFalse(calculator.shouldSuggest(new BigDecimal("5.00")));
        assertFalse(calculator.shouldSuggest(null));
    }

    @Test
    void adjustmentIsRelativeToFactoryConsumption() {
        assertEquals(new BigDecimal("19.66"),
                calculator.adjustmentPercent(new BigDecimal("7.00"), FACTORY, "petrol"));
        // LPG: 7,00 / (5,85 × 1,20) − 1
        assertEquals(new BigDecimal("-0.28"),
                calculator.adjustmentPercent(new BigDecimal("7.00"), FACTORY, "lpg"));
    }

    @Test
    void adjustmentOutsideLimitsIsRejected() {
        EffectiveConsumption ten = consumption("10", "10");
        assertEquals(new BigDecimal("100.00"), calculator.adjustmentPercent(new BigDecimal("20"), ten, "petrol"));
        assertEquals(new BigDecimal("-50.00"), calculator.adjustmentPercent(new BigDecimal("5"), ten, "petrol"));

        assertThrows(IllegalArgumentException.class,
                () -> calculator.adjustmentPercent(new BigDecimal("20.01"), ten, "petrol"));
        assertThrows(IllegalArgumentException.class,
                () -> calculator.adjustmentPercent(new BigDecimal("4.99"), ten, "petrol"));
        assertThrows(IllegalArgumentException.class, () -> calculator.adjustmentPercent(new BigDecimal("7"),
                new EffectiveConsumption(null, null), "petrol"));
    }

    private static EffectiveConsumption consumption(String city, String highway) {
        return new EffectiveConsumption(new BigDecimal(city), new BigDecimal(highway));
    }

    private FuelLog full(int km, String liters) {
        return log("petrol", km, liters, true);
    }

    private FuelLog partial(int km, String liters) {
        return log("petrol", km, liters, false);
    }

    private FuelLog log(String fuelType, int km, String liters, boolean fullTank) {
        FuelLog log = new FuelLog();
        log.setId(nextId++);
        log.setFueledAt(LocalDate.of(2026, 1, 1));
        log.setFuelType(fuelType);
        log.setOdometerKm(km);
        log.setLiters(new BigDecimal(liters));
        log.setIsFullTank(fullTank);
        return log;
    }
}
