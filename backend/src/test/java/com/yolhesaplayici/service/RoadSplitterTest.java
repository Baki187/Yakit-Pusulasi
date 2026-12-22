package com.yolhesaplayici.service;

import com.yolhesaplayici.service.RoadSplitter.RoadSplit;
import com.yolhesaplayici.service.RoutingResult.Step;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;

class RoadSplitterTest {

    private final RoadSplitter splitter = new RoadSplitter();

    @Test
    void stepAtThresholdIsHighwayAndBelowIsCity() {
        // 1000 m / 45 sn = 80 km/sa; 1000 m / 45,1 sn ≈ 79,8 km/sa
        assertSplit(0, 1, splitter.split(List.of(new Step(1000, 45))));
        assertSplit(1, 0, splitter.split(List.of(new Step(1000, 45.1))));
    }

    @Test
    void stepsAreSummedByRoadType() {
        assertSplit(3.5, 30, splitter.split(List.of(
                new Step(1500, 200), new Step(10_000, 360), new Step(20_000, 700), new Step(2000, 180))));
    }

    @Test
    void stepWithoutDurationIsCity() {
        assertSplit(0.5, 0, splitter.split(List.of(new Step(500, 0), new Step(0, 0))));
    }

    private static void assertSplit(double cityKm, double highwayKm, RoadSplit split) {
        assertEquals(cityKm, split.cityKm().doubleValue(), 1e-9);
        assertEquals(highwayKm, split.highwayKm().doubleValue(), 1e-9);
    }
}
