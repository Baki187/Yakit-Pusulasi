package com.yolhesaplayici.dto;

public record TrimSearchResultDto(
    Long trimId,
    String brandName,
    String modelName,
    String trimName,
    Integer year,
    String engineFuelType
) {}
