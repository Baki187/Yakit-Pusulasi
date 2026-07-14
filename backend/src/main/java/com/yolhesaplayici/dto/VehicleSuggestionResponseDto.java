package com.yolhesaplayici.dto;

import java.time.LocalDateTime;
import java.util.Map;

public record VehicleSuggestionResponseDto(
    Long id,
    String userId,
    String brandName,
    String modelName,
    Integer year,
    String engineInfo,
    String fuelType,
    Map<String, Object> consumptionData,
    String status,
    String adminNote,
    LocalDateTime submittedAt,
    LocalDateTime reviewedAt
) {}
