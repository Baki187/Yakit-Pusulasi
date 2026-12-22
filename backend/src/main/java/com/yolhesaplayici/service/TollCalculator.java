package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.TollItemDto;
import com.yolhesaplayici.entity.TollPoint;
import com.yolhesaplayici.entity.TollRoad;
import com.yolhesaplayici.service.TollTariffCache.Tariffs;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.stream.Collectors;

/** Bir bacağın geçtiği ücretli köprü, tünel ve otoyolları bulur. Rota geometrisi loglanmaz. */
@Component
@RequiredArgsConstructor
public class TollCalculator {

    private static final int SCALE = 2;
    /** Bundan kısa kullanım kavşak geçişi sayılır */
    private static final double MIN_ROAD_METERS = 2000;
    private static final String HIGHWAY = "HIGHWAY";

    private final TollTariffCache tollTariffCache;

    /** @param partial adım geometrisi eksik olduğu için otoyol ücreti hesaplanamadıysa true */
    public record LegTolls(List<TollItemDto> items, boolean partial) {}

    /** @param direction 'OUTBOUND' | 'RETURN' */
    public LegTolls calculate(String direction, RoutingResult route) {
        Tariffs tariffs = tollTariffCache.get();
        List<TollItemDto> items = new ArrayList<>();
        for (TollPoint point : tariffs.points()) {
            if (passesNear(route.geometry(), point)) {
                items.add(new TollItemDto(point.getName(), point.getType().toUpperCase(Locale.ROOT),
                        point.getPriceTl().setScale(SCALE, RoundingMode.HALF_UP), true, direction, null,
                        point.getTariffDate()));
            }
        }
        if (!hasStepGeometry(route.steps())) {
            return new LegTolls(items, true);
        }
        for (TollRoad road : tariffs.roads()) {
            double meters = metersOn(road, route.steps());
            if (meters >= MIN_ROAD_METERS) {
                BigDecimal km = BigDecimal.valueOf(meters).movePointLeft(3);
                items.add(new TollItemDto(road.getName(), HIGHWAY, roadPrice(road, km), true, direction,
                        km.setScale(SCALE, RoundingMode.HALF_UP), road.getTariffDate()));
            }
        }
        return new LegTolls(items, false);
    }

    // ---- köprü ve tünel ----

    private static boolean passesNear(List<double[]> geometry, TollPoint point) {
        double lat = point.getLatitude().doubleValue();
        double lon = point.getLongitude().doubleValue();
        for (int i = 1; i < geometry.size(); i++) {
            if (GeoMath.distanceToSegmentMeters(lat, lon, geometry.get(i - 1), geometry.get(i))
                    <= point.getDetectionRadiusM()) {
                return true;
            }
        }
        return false;
    }

    // ---- otoyol ----

    private static boolean hasStepGeometry(List<RoutingResult.Step> steps) {
        return !steps.isEmpty()
                && steps.stream().noneMatch(step -> step.geometry() == null || step.geometry().isEmpty());
    }

    private static double metersOn(TollRoad road, List<RoutingResult.Step> steps) {
        Set<String> roadCodes = parseCodes(road.getRoadRef());
        double meters = 0;
        for (RoutingResult.Step step : steps) {
            if (matches(road, roadCodes, step)) {
                meters += metersInside(road, step.geometry());
            }
        }
        return meters;
    }

    private static boolean matches(TollRoad road, Set<String> roadCodes, RoutingResult.Step step) {
        if (!roadCodes.isEmpty()) {
            return parseCodes(step.ref()).stream().anyMatch(roadCodes::contains);
        }
        return road.getNamePattern() != null && step.name() != null
                && step.name().toLowerCase(Locale.ROOT).contains(road.getNamePattern().toLowerCase(Locale.ROOT));
    }

    /** Orta noktası kaydın sınırları içinde kalan doğru parçalarının toplam uzunluğu */
    private static double metersInside(TollRoad road, List<double[]> geometry) {
        double meters = 0;
        for (int i = 1; i < geometry.size(); i++) {
            double[] start = geometry.get(i - 1);
            double[] end = geometry.get(i);
            if (isBetween((start[1] + end[1]) / 2, road.getMinLat(), road.getMaxLat())
                    && isBetween((start[0] + end[0]) / 2, road.getMinLng(), road.getMaxLng())) {
                meters += GeoMath.distanceMeters(start[1], start[0], end[1], end[0]);
            }
        }
        return meters;
    }

    private static boolean isBetween(double value, BigDecimal min, BigDecimal max) {
        return (min == null || value >= min.doubleValue()) && (max == null || value <= max.doubleValue());
    }

    private static BigDecimal roadPrice(TollRoad road, BigDecimal km) {
        BigDecimal usedKm = km.min(road.getLengthKm());
        return road.getFullPriceTl().multiply(usedKm).divide(road.getLengthKm(), SCALE, RoundingMode.HALF_UP);
    }

    /** {@code "O-4;E80"} → {O-4, E80}. Tam eşitlik için parçalanır; "içerir" araması O-4 ile O-41'i karıştırırdı. */
    static Set<String> parseCodes(String ref) {
        if (ref == null) {
            return Set.of();
        }
        return Arrays.stream(ref.split("[;,]"))
                .map(code -> code.strip().toUpperCase(Locale.ROOT))
                .filter(code -> !code.isEmpty())
                .collect(Collectors.toSet());
    }
}
