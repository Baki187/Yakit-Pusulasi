package com.yolhesaplayici.dto;

import lombok.Builder;
import lombok.Data;

import java.util.List;

@Data
@Builder
public class RouteLegCost {
    private double totalDistanceKm;
    private double cityKm;
    private double highwayKm;
    private double estimatedFuelL; // Elektrikli araçlar için kWh'i temsil eder. PHEV elektrik modunda: benzin litresi
    private Double electricKwh;    // Yalnızca PHEV elektrik modu: elektrikle gidilen kısmın tüketimi (kWh)
    private Double petrolL;        // Yalnızca PHEV elektrik modu: menzil bitince benzinle gidilen kısmın tüketimi (L)
    private double totalCostTL;
    private List<OsrmSegment> segments;
    private List<List<Double>> routeGeometry;
}

