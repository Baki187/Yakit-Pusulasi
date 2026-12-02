package com.yolhesaplayici.dto;

import lombok.Builder;
import lombok.Data;

import java.time.LocalDateTime;

@Data
@Builder
public class RouteCostResponse {
    private RouteLegCost outbound;
    private RouteLegCost returnLeg; // Java'da "return" keyword olduğu için returnLeg kullanıldı
    private CombinedCost combined;
    private double fuelPriceUsed;
    private String fuelPriceSource; // "api" veya "custom"
    private LocalDateTime fuelPriceUpdatedAt; // "api" kaynağında fiyatın son güncellenme zamanı (custom ise null)
    private boolean fuelPriceStale;           // true ise kullanılan API fiyatı güncel değil
    
    @Data
    @Builder
    public static class CombinedCost {
        private double totalDistanceKm;
        private double estimatedFuelL; // Veya kWh
        private double totalCostTL;
    }
}
