package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.UserVehicle;
import com.yolhesaplayici.service.ConsumptionResolver.EffectiveConsumption;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

import java.math.BigDecimal;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

class ConsumptionResolverTest {

    private final ConsumptionResolver resolver = new ConsumptionResolver();

    @Test
    void factoryValuesAreUsedWithoutPersonalConsumption() {
        assertEffective("6.80", "4.90", trim("petrol", "6.80", "4.90"), vehicle(null, null, null));
    }

    @ParameterizedTest
    @CsvSource({
            "10,  6.80, 4.90, 7.48, 5.39",
            "-20, 6.80, 4.90, 5.44, 3.92",
            "0,   6.80, 4.90, 6.80, 4.90",
            "5,   4.50, 3.70, 4.73, 3.89", // 4.725 ve 3.885: yarım yukarı
            "-50, 0.01, 3.33, 0.01, 1.67"
    })
    void percentAdjustsBothValuesAndRoundsHalfUp(String percent, String factoryCity, String factoryHighway,
                                                 String city, String highway) {
        assertEffective(city, highway, trim("petrol", factoryCity, factoryHighway), vehicle(percent, null, null));
    }

    @Test
    void singleCustomValueLeavesTheOtherAtFactory() {
        Trim trim = trim("diesel", "4.50", "3.60");

        assertEffective("5.25", "3.60", trim, vehicle(null, "5.25", null));
        assertEffective("4.50", "4.10", trim, vehicle(null, null, "4.10"));
        assertEffective("5.25", "4.10", trim, vehicle(null, "5.25", "4.10"));
    }

    @Test
    void phevElectricConsumptionIsNotAdjusted() {
        Trim trim = trim("phev", "6.50", "5.50");
        trim.setConsumptionElectricKwh100km(new BigDecimal("17.00"));

        assertEffective("7.15", "6.05", trim, vehicle("10", null, null));
        assertEquals(new BigDecimal("17.00"), trim.getConsumptionElectricKwh100km());
    }

    @Test
    void electricVehicleIsAdjustedInKwh() {
        assertEffective("17.05", "18.70", trim("electric", "15.50", "17.00"), vehicle("10", null, null));
    }

    @Test
    void missingFactoryValueStaysNull() {
        EffectiveConsumption effective = resolver.resolve(trim("petrol", null, null), vehicle("10", null, null));

        assertNull(effective.city());
        assertNull(effective.highway());
    }

    @ParameterizedTest
    @CsvSource({"7.255, 7.26", "7.254, 7.25", "-10.005, -10.01", "0.004, 0.00", "0.005, 0.01",
            "1e-999999999, 0.00", "0e999999999, 0.00"})
    void roundUsesTwoDecimalsHalfUp(BigDecimal value, BigDecimal expected) {
        assertEquals(expected, ConsumptionResolver.round(value));
    }

    @Test
    void roundDoesNotExpandHugeValues() {
        BigDecimal huge = new BigDecimal("1e999999999");

        assertEquals(huge, ConsumptionResolver.round(huge));
        assertNull(ConsumptionResolver.round(null));
    }

    private void assertEffective(String city, String highway, Trim trim, UserVehicle vehicle) {
        assertEquals(new EffectiveConsumption(new BigDecimal(city), new BigDecimal(highway),
                        vehicle.getCustomConsumptionCityL100km() != null,
                        vehicle.getCustomConsumptionHighwayL100km() != null),
                resolver.resolve(trim, vehicle));
    }

    private static Trim trim(String fuelType, String city, String highway) {
        Trim trim = new Trim();
        trim.setEngineFuelType(fuelType);
        trim.setConsumptionCityL100km(decimal(city));
        trim.setConsumptionHighwayL100km(decimal(highway));
        return trim;
    }

    private static UserVehicle vehicle(String percent, String city, String highway) {
        UserVehicle vehicle = new UserVehicle();
        vehicle.setConsumptionAdjustmentPercent(decimal(percent));
        vehicle.setCustomConsumptionCityL100km(decimal(city));
        vehicle.setCustomConsumptionHighwayL100km(decimal(highway));
        return vehicle;
    }

    private static BigDecimal decimal(String value) {
        return value == null ? null : new BigDecimal(value);
    }
}
