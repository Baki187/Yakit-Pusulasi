package com.yolhesaplayici.service;

import com.yolhesaplayici.service.ConsumptionResolver.EffectiveConsumption;
import com.yolhesaplayici.service.FuelCostCalculator.FuelPlan;
import com.yolhesaplayici.service.FuelCostCalculator.LegFuel;
import com.yolhesaplayici.service.FuelCostCalculator.PhevElectric;
import com.yolhesaplayici.service.RoadSplitter.RoadSplit;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

class FuelCostCalculatorTest {

    private final FuelCostCalculator calculator = new FuelCostCalculator();

    @Test
    void petrolUsesCityAndHighwayConsumption() {
        LegFuel leg = single("petrol", "6", "4", "42", "100", "100");

        assertFuel("10.00", "420.00", leg); // 100 km × 6/100 + 100 km × 4/100
        assertNull(leg.electricKwh());
        assertNull(leg.petrolL());
    }

    @Test
    void dieselAmountAndCostAreRoundedHalfUp() {
        // 10,1 × 4,5/100 + 33,3 × 3,6/100 = 1,6533 L × 41 = 67,7853 ₺ (yuvarlanmış miktarla değil)
        assertFuel("1.65", "67.79", single("diesel", "4.5", "3.6", "41", "10.1", "33.3"));
        assertFuel("0.13", "0.13", single("diesel", "12.5", "5", "1", "1", "0")); // 0,125 → 0,13
    }

    @Test
    void lpgUsesTwentyPercentMore() {
        assertFuel("12.00", "222.00", single("lpg", "6", "4", "18.5", "100", "100"));
    }

    @Test
    void lpgFactorIsNotAppliedToDirectlyEnteredConsumption() {
        assertFuel("10.00", "185.00", lpg(true, true));
        assertFuel("10.80", "199.80", lpg(true, false));  // 6 + 4 × 1,2
        assertFuel("11.20", "207.20", lpg(false, true));  // 6 × 1,2 + 4
        assertFuel("12.00", "222.00", lpg(false, false));
    }

    @Test
    void electricAmountIsKwh() {
        LegFuel leg = single("electric", "15", "20", "5.5", "20", "100");

        assertFuel("23.00", "126.50", leg);
        assertNull(leg.petrolL());
    }

    @Test
    void phevRangeEndsOnOutboundAndIsNotRechargedForReturn() {
        List<LegFuel> legs = phev(60, km(230, 230), km(50, 50));

        // Gidiş: 60 km × 17/100 kWh, 400 km × 6/100 L
        assertPhev("10.20", "24.00", "1064.10", legs.get(0));
        assertPhev("0.00", "6.00", "252.00", legs.get(1));
    }

    @Test
    void phevRemainingRangeIsUsedOnReturn() {
        List<LegFuel> legs = phev(60, km(20, 20), km(20, 20));

        assertPhev("6.80", "0.00", "37.40", legs.get(0));
        assertPhev("3.40", "1.20", "69.10", legs.get(1)); // 20 km elektrik + 20 km benzin
    }

    @Test
    void phevWithoutRangeUsesOnlyPetrol() {
        assertPhev("0.00", "6.00", "252.00", phev(0, km(50, 50)).get(0));
    }

    @Test
    void phevPetrolPartKeepsCityHighwayRatio() {
        FuelPlan plan = new FuelPlan("electric", new EffectiveConsumption(bd("8"), bd("5")), bd("5.5"),
                new PhevElectric(bd("17"), bd("50"), bd("42")));

        // 100 km'nin yarısı benzinle: (80 × 8/100 + 20 × 5/100) / 2 = 3,7 L
        assertEquals(bd("3.70"), calculator.calculate(plan, List.of(km(80, 20))).get(0).petrolL());
    }

    @Test
    void phevZeroLengthLegCostsNothing() {
        assertPhev("0.00", "0.00", "0.00", phev(60, km(0, 0)).get(0));
    }

    /** 100 km şehir içi × 6 L, 100 km otoyol × 4 L, 18,5 ₺/L */
    private LegFuel lpg(boolean cityDirect, boolean highwayDirect) {
        FuelPlan plan = new FuelPlan("lpg",
                new EffectiveConsumption(bd("6"), bd("4"), cityDirect, highwayDirect), bd("18.5"), null);
        return calculator.calculate(plan, List.of(km(100, 100))).get(0);
    }

    private LegFuel single(String fuel, String city, String highway, String price, String cityKm, String highwayKm) {
        FuelPlan plan = new FuelPlan(fuel, new EffectiveConsumption(bd(city), bd(highway)), bd(price), null);
        return calculator.calculate(plan, List.of(new RoadSplit(bd(cityKm), bd(highwayKm)))).get(0);
    }

    /** Elektrik 17 kWh/100 km × 5,5 ₺; benzin 6 L/100 km × 42 ₺ */
    private List<LegFuel> phev(int rangeKm, RoadSplit... legs) {
        return calculator.calculate(new FuelPlan("electric", new EffectiveConsumption(bd("6"), bd("6")), bd("5.5"),
                new PhevElectric(bd("17"), BigDecimal.valueOf(rangeKm), bd("42"))), List.of(legs));
    }

    private static RoadSplit km(int city, int highway) {
        return new RoadSplit(BigDecimal.valueOf(city), BigDecimal.valueOf(highway));
    }

    private static void assertFuel(String amount, String cost, LegFuel leg) {
        assertEquals(bd(amount), leg.amount());
        assertEquals(bd(cost), leg.costTl());
    }

    private static void assertPhev(String kwh, String petrolL, String cost, LegFuel leg) {
        assertFuel(kwh, cost, leg);
        assertEquals(bd(kwh), leg.electricKwh());
        assertEquals(bd(petrolL), leg.petrolL());
    }

    private static BigDecimal bd(String value) {
        return new BigDecimal(value);
    }
}
