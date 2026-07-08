package com.yolhesaplayici.dto;

import lombok.Data;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Min;

@Data
public class RouteCostRequest {

    @NotNull(message = "Başlangıç noktası zorunludur")
    private Coordinate origin;

    @NotNull(message = "Hedef noktası zorunludur")
    private Coordinate destination;

    @NotNull(message = "trimId zorunludur")
    private Long trimId;

    @NotNull(message = "activeFuelType zorunludur")
    private String activeFuelType;

    @Min(value = 0, message = "Fiyat negatif olamaz")
    private Double customFuelPrice;

    private boolean roundTrip = false;

    @Data
    public static class Coordinate {
        private double lat;
        private double lon;
    }
}
