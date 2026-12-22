package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.TollItemDto;
import com.yolhesaplayici.entity.TollPoint;
import com.yolhesaplayici.entity.TollRoad;
import com.yolhesaplayici.service.RoutingResult.Step;
import com.yolhesaplayici.service.TollCalculator.LegTolls;
import com.yolhesaplayici.service.TollTariffCache.Tariffs;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

/** Rotalar 29. boylam boyunca kuzeye gider: 0,1 enlem derecesi 11,12 km'dir. */
class TollCalculatorTest {

    private static final LocalDate TARIFF_DATE = LocalDate.of(2026, 7, 1);

    private final TollTariffCache cache = mock(TollTariffCache.class);
    private final TollCalculator calculator = new TollCalculator(cache);

    // ---- köprü ve tünel ----

    @Test
    void bridgeBetweenDistantRoutePointsIsDetectedOnce() {
        givenPoints(point("bridge", 300));

        // Rota noktaları köprüden kilometrelerce uzakta; çizgi üzerinden iki kez geçiyor
        List<TollItemDto> items = calculator.calculate("RETURN",
                route(List.of(at(40.9), at(41.1), at(40.9)))).items();

        assertEquals(List.of(new TollItemDto("Geçiş", "BRIDGE", new BigDecimal("59.00"), true, "RETURN", null,
                TARIFF_DATE)), items);
    }

    @Test
    void radiusIsTheLimit() {
        List<double[]> line = List.of(new double[]{28.9, 41.001}, new double[]{29.1, 41.001}); // 111,2 m kuzeyden

        givenPoints(point("bridge", 112));
        assertEquals(1, calculator.calculate("OUTBOUND", route(line)).items().size());
        givenPoints(point("bridge", 111));
        assertEquals(List.of(), calculator.calculate("OUTBOUND", route(line)).items());
    }

    @Test
    void typeDoesNotDependOnSystemLanguage() {
        Locale before = Locale.getDefault();
        try {
            Locale.setDefault(Locale.forLanguageTag("tr-TR")); // Türkçede "i" harfi "İ" olur
            givenPoints(point("bridge", 300), point("tunnel", 300));
            assertEquals(List.of("BRIDGE", "TUNNEL"), calculator.calculate("OUTBOUND",
                    route(List.of(at(40.9), at(41.1)))).items().stream().map(TollItemDto::type).toList());
        } finally {
            Locale.setDefault(before);
        }
    }

    // ---- otoyol ----

    @Test
    void roadCodesAreParsed() {
        assertEquals(Set.of("O-4", "E80"), TollCalculator.parseCodes(" o-4 ; E80"));
        assertEquals(Set.of("O-21", "O-51"), TollCalculator.parseCodes("O-21,O-51"));
        assertEquals(Set.of(), TollCalculator.parseCodes(" ; ,"));
        assertEquals(Set.of(), TollCalculator.parseCodes(null));
    }

    @ParameterizedTest
    @CsvSource({"O-4;E80, 1", "e80; o-4, 1", "O-41, 0", "O-4A, 0", "D-100, 0", ", 0"})
    void roadCodeMustMatchExactly(String stepRef, int expectedItems) {
        givenRoads(road("O-4", "100", "111.2"));

        assertEquals(expectedItems, calculator.calculate("OUTBOUND",
                route(step(stepRef, null, 41, 41.5))).items().size());
    }

    @Test
    void anyOfTheRoadsCodesMatches() {
        givenRoads(road("O-21,O-51", "100", "111.2"));

        TollItemDto item = onlyItem(route(step("O-21", null, 41, 41.2), step("D-750", null, 41.2, 41.3),
                step("O-51", null, 41.3, 41.6)));

        assertEquals(new BigDecimal("55.60"), item.distanceKm()); // aradaki D-750 sayılmaz
        assertEquals(new BigDecimal("50.00"), item.amountTl());
    }

    @Test
    void namePatternIsUsedOnlyWithoutRoadCode() {
        TollRoad byName = road(null, "100", "111.2");
        byName.setNamePattern("kuzey ege");
        givenRoads(byName);
        assertEquals("HIGHWAY", onlyItem(route(step(null, "Kuzey Ege Otoyolu", 41, 41.5))).type());
        assertEquals(List.of(), calculator.calculate("OUTBOUND", route(step("O-33", null, 41, 41.5))).items());

        byName.setRoadRef("O-33");
        assertEquals(List.of(), calculator.calculate("OUTBOUND",
                route(step("D-550", "Kuzey Ege Otoyolu", 41, 41.5))).items());
    }

    @Test
    void sameCodeIsSplitByArea() {
        TollRoad south = road("O-7", "100", "11.1");
        south.setName("Güney");
        south.setMaxLat(new BigDecimal("41.1"));
        TollRoad north = road("O-7", "300", "33.4");
        north.setName("Kuzey");
        north.setMinLat(new BigDecimal("41.1"));
        TollRoad elsewhere = road("O-7", "500", "10");
        elsewhere.setMinLng(new BigDecimal("30"));
        givenRoads(south, north, elsewhere);

        List<TollItemDto> items = calculator.calculate("OUTBOUND", route(new Step(0, 0, null, "O-7",
                List.of(at(41), at(41.1), at(41.2), at(41.4))))).items();

        assertEquals(List.of("Güney", "Kuzey"), items.stream().map(TollItemDto::name).toList());
        assertEquals(new BigDecimal("11.12"), items.get(0).distanceKm());
        assertEquals(new BigDecimal("33.36"), items.get(1).distanceKm());
    }

    @Test
    void priceIsProportionalAndCappedAtFullPrice() {
        givenRoads(road("O-4", "432", "111.2"));

        // 27,80 / 111,2 km
        assertEquals(new BigDecimal("108.00"), onlyItem(route(step("O-4", null, 41, 41.25))).amountTl());

        TollItemDto longer = onlyItem(route(step("O-4", null, 41, 43)));
        assertEquals(new BigDecimal("432.00"), longer.amountTl());
        assertEquals(new BigDecimal("222.39"), longer.distanceKm());
    }

    @Test
    void lessThanTwoKilometersIsFree() {
        givenRoads(road("O-4", "432", "100"));

        assertEquals(List.of(), calculator.calculate("OUTBOUND", route(step("O-4", null, 41, 41.0179))).items());
        assertEquals(new BigDecimal("2.00"), onlyItem(route(step("O-4", null, 41, 41.018))).distanceKm());
    }

    @Test
    void missingStepGeometrySkipsRoadsButKeepsBridges() {
        TollPoint bridge = point("bridge", 300);
        when(cache.get()).thenReturn(new Tariffs(List.of(bridge), List.of(road("O-4", "432", "100"))));
        List<double[]> line = List.of(at(40.9), at(41.5));
        Step complete = step("O-4", null, 40.9, 41.5);

        for (List<Step> steps : List.of(List.of(complete, new Step(1000, 60, null, "O-4", null)),
                List.of(complete, new Step(1000, 60, null, "O-4", List.of())), List.<Step>of())) {
            LegTolls tolls = calculator.calculate("OUTBOUND", new RoutingResult(1, 1, steps, line));
            assertTrue(tolls.partial());
            assertEquals(List.of("BRIDGE"), tolls.items().stream().map(TollItemDto::type).toList());
        }

        LegTolls full = calculator.calculate("OUTBOUND", new RoutingResult(1, 1, List.of(complete), line));
        assertFalse(full.partial());
        assertEquals(2, full.items().size());
    }

    @Test
    void withoutTariffsNothingIsCharged() {
        when(cache.get()).thenReturn(new Tariffs(List.of(), List.of()));

        LegTolls tolls = calculator.calculate("OUTBOUND", route(step("O-4", null, 41, 42)));

        assertEquals(List.of(), tolls.items());
        assertFalse(tolls.partial());
    }

    // --- yardımcılar ---

    private TollItemDto onlyItem(RoutingResult route) {
        List<TollItemDto> items = calculator.calculate("OUTBOUND", route).items();
        assertEquals(1, items.size());
        assertTrue(items.get(0).estimated());
        assertEquals("OUTBOUND", items.get(0).direction());
        assertEquals(TARIFF_DATE, items.get(0).tariffDate());
        return items.get(0);
    }

    private void givenPoints(TollPoint... points) {
        when(cache.get()).thenReturn(new Tariffs(List.of(points), List.of()));
    }

    private void givenRoads(TollRoad... roads) {
        when(cache.get()).thenReturn(new Tariffs(List.of(), List.of(roads)));
    }

    private static double[] at(double lat) {
        return new double[]{29, lat};
    }

    private static Step step(String ref, String name, double fromLat, double toLat) {
        return new Step(0, 0, name, ref, List.of(at(fromLat), at(toLat)));
    }

    private static RoutingResult route(Step... steps) {
        return new RoutingResult(0, 0, List.of(steps),
                Arrays.stream(steps).flatMap(step -> step.geometry().stream()).toList());
    }

    private static RoutingResult route(List<double[]> geometry) {
        return new RoutingResult(0, 0, List.of(new Step(0, 0, null, null, geometry)), geometry);
    }

    private static TollPoint point(String type, int radius) {
        TollPoint point = new TollPoint();
        point.setName("Geçiş");
        point.setType(type);
        point.setLatitude(new BigDecimal("41"));
        point.setLongitude(new BigDecimal("29"));
        point.setDetectionRadiusM(radius);
        point.setPriceTl(new BigDecimal("59"));
        point.setTariffDate(TARIFF_DATE);
        return point;
    }

    private static TollRoad road(String ref, String price, String lengthKm) {
        TollRoad road = new TollRoad();
        road.setName("Otoyol");
        road.setRoadRef(ref);
        road.setFullPriceTl(new BigDecimal(price));
        road.setLengthKm(new BigDecimal(lengthKm));
        road.setTariffDate(TARIFF_DATE);
        return road;
    }
}
