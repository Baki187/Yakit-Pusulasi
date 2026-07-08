package com.yolhesaplayici.dto;

import lombok.Builder;
import lombok.Data;

@Data
@Builder
public class RouteCostResponse {
    private RouteLegCost outbound;
    private RouteLegCost returnLeg; // Java'da "return" keyword olduğu için returnLeg kullanıldı
    private CombinedCost combined;
    private double fuelPriceUsed;
    private String fuelPriceSource; // "api" veya "custom"
    
    @Data
    @Builder
    public static class CombinedCost {
        private double totalDistanceKm;
        private double estimatedFuelL; // Veya kWh
        private double totalCostTL;
    }
}
