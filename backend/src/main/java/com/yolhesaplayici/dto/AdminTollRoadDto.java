package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

public record AdminTollRoadDto(
    Long id,
    String name,
    String roadRef,
    String namePattern,
    BigDecimal fullPriceTl,
    BigDecimal lengthKm,
    BigDecimal minLat,
    BigDecimal maxLat,
    BigDecimal minLng,
    BigDecimal maxLng,
    LocalDate tariffDate,
    boolean active,
    LocalDateTime updatedAt,
    AdminTollsResponseDto.UserRef updatedBy
) {}
