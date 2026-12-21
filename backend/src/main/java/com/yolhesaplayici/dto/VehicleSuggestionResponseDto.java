package com.yolhesaplayici.dto;

import java.time.LocalDateTime;

public record VehicleSuggestionResponseDto(
    Long id,
    String brandName,
    String modelName,
    Integer year,
    String engineInfo,
    String fuelType,
    SuggestedConsumptionDto consumption,
    String status,
    String adminNote,
    LocalDateTime submittedAt,
    LocalDateTime reviewedAt,
    Long approvedTrimId
) {}
