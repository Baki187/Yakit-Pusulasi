package com.yolhesaplayici.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class OsrmRouteResponse {
    private double totalDistanceKm;
    private double totalDurationSec;
    private double cityKm;
    private double highwayKm;
    private List<OsrmSegment> segments;
    private List<List<Double>> routeGeometry;
}
