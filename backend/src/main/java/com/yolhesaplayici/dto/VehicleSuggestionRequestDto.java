package com.yolhesaplayici.dto;

import java.util.Map;

public record VehicleSuggestionRequestDto(
    String brandName,
    String modelName,
    Integer year,
    String engineInfo,
    String fuelType,
    Map<String, Object> consumptionData
) {}
