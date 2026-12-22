package com.yolhesaplayici.service;

/** Yeryüzü uzaklık hesapları (metre). Çizgi noktaları rota geometrisindeki gibi [boylam, enlem] çiftidir. */
final class GeoMath {

    private static final double EARTH_RADIUS_METERS = 6_371_000;
    private static final double METERS_PER_DEGREE = Math.toRadians(1) * EARTH_RADIUS_METERS;

    private GeoMath() {
    }

    /** Kuş uçuşu uzaklık (haversine) */
    static double distanceMeters(double latA, double lonA, double latB, double lonB) {
        double a = Math.toRadians(latA);
        double b = Math.toRadians(latB);
        double sinLat = Math.sin((b - a) / 2);
        double sinLon = Math.sin(Math.toRadians(lonB - lonA) / 2);
        double h = sinLat * sinLat + Math.cos(a) * Math.cos(b) * sinLon * sinLon;
        return 2 * EARTH_RADIUS_METERS * Math.asin(Math.min(1, Math.sqrt(h)));
    }

    /**
     * Noktanın [start, end] doğru parçasına en kısa uzaklığı. Noktanın çevresi düz kabul edilir; tespit
     * yarıçapı (en çok 2 km) ölçeğinde hata önemsizdir.
     */
    static double distanceToSegmentMeters(double lat, double lon, double[] start, double[] end) {
        double metersPerLonDegree = METERS_PER_DEGREE * Math.cos(Math.toRadians(lat));
        double startX = (start[0] - lon) * metersPerLonDegree;
        double startY = (start[1] - lat) * METERS_PER_DEGREE;
        double dx = (end[0] - start[0]) * metersPerLonDegree;
        double dy = (end[1] - start[1]) * METERS_PER_DEGREE;
        double lengthSquared = dx * dx + dy * dy;
        // Parça üzerindeki en yakın yer: 0 başlangıç, 1 bitiş
        double t = lengthSquared == 0 ? 0
                : Math.max(0, Math.min(1, -(startX * dx + startY * dy) / lengthSquared));
        return Math.hypot(startX + t * dx, startY + t * dy);
    }
}
