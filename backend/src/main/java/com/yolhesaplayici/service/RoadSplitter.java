package com.yolhesaplayici.service;

import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.util.List;

/** Yolu şehir içi ve otoyol olarak ayırır: ortalama hızı 80 km/sa ve üstünde olan adım otoyoldur. */
@Component
public class RoadSplitter {

    private static final double HIGHWAY_MIN_KMH = 80;
    /** m/sn → km/sa */
    private static final double KMH_PER_MPS = 3.6;

    /** Yuvarlanmamış uzunluklar */
    public record RoadSplit(BigDecimal cityKm, BigDecimal highwayKm) {}

    public RoadSplit split(List<RoutingResult.Step> steps) {
        BigDecimal cityMeters = BigDecimal.ZERO;
        BigDecimal highwayMeters = BigDecimal.ZERO;
        for (RoutingResult.Step step : steps) {
            BigDecimal meters = BigDecimal.valueOf(step.distanceMeters());
            if (isHighway(step)) {
                highwayMeters = highwayMeters.add(meters);
            } else {
                cityMeters = cityMeters.add(meters);
            }
        }
        return new RoadSplit(cityMeters.movePointLeft(3), highwayMeters.movePointLeft(3));
    }

    /** Süresi bilinmeyen (0) adımın hızı hesaplanamaz; şehir içi sayılır. */
    private static boolean isHighway(RoutingResult.Step step) {
        return step.durationSeconds() > 0
                && step.distanceMeters() * KMH_PER_MPS >= HIGHWAY_MIN_KMH * step.durationSeconds();
    }
}
