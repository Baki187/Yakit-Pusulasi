package com.yolhesaplayici.dto;

public record TopVehicleDto(
    Long trimId,
    String brandName,
    String modelName,
    String trimName,
    Integer year,
    long count
) {}
