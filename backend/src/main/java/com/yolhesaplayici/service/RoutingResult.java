package com.yolhesaplayici.service;

import java.util.List;

/** Rota servisinin yanıtı (iç tip; API'de görünmez). Geometri [boylam, enlem] çiftleridir. */
public record RoutingResult(
    double distanceMeters,
    double durationSeconds,
    List<Step> steps,
    List<double[]> geometry
) {
    /**
     * @param name     yol adı; olmayabilir
     * @param ref      yol kodları, ör. {@code O-4;E80}; olmayabilir
     * @param geometry adımın çizgisi; yanıtta yoksa null
     */
    public record Step(double distanceMeters, double durationSeconds, String name, String ref,
                       List<double[]> geometry) {}
}
