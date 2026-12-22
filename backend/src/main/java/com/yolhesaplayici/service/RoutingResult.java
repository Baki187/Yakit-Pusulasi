package com.yolhesaplayici.service;

import java.util.List;

/** Rota servisinin yanıtı (iç tip; API'de görünmez). Geometri [boylam, enlem] çiftleridir. */
public record RoutingResult(
    double distanceMeters,
    double durationSeconds,
    List<Step> steps,
    List<double[]> geometry
) {
    public record Step(double distanceMeters, double durationSeconds) {}
}
