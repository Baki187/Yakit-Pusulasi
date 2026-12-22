package com.yolhesaplayici.service;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class GeoMathTest {

    /** Bir enlem derecesi, 6371 km yarıçapla */
    private static final double DEGREE = 111_194.93;

    @Test
    void distanceBetweenPoints() {
        assertEquals(0, GeoMath.distanceMeters(41, 29, 41, 29));
        assertEquals(DEGREE, GeoMath.distanceMeters(41, 29, 42, 29), 0.1);
        assertEquals(DEGREE / 2, GeoMath.distanceMeters(60, 29, 60, 30), 5); // boylam aralığı enlemle daralır
    }

    @Test
    void segmentMiddleIsNearWhileEndsAreFar() {
        double[] west = {28.9, 41.001};
        double[] east = {29.1, 41.001};

        assertTrue(GeoMath.distanceMeters(41, 29, west[1], west[0]) > 8000);
        assertTrue(GeoMath.distanceMeters(41, 29, east[1], east[0]) > 8000);
        assertEquals(DEGREE / 1000, GeoMath.distanceToSegmentMeters(41, 29, west, east), 0.1);
    }

    @Test
    void beyondSegmentEndDistanceIsToNearestEnd() {
        double[] near = {29, 41.01};
        double[] far = {29, 41.05};

        assertEquals(DEGREE / 100, GeoMath.distanceToSegmentMeters(41, 29, near, far), 0.1);
        assertEquals(DEGREE / 100, GeoMath.distanceToSegmentMeters(41, 29, far, near), 0.1);
        assertEquals(DEGREE / 100, GeoMath.distanceToSegmentMeters(41, 29, near, near), 0.1); // uzunluğu 0 olan parça
    }
}
