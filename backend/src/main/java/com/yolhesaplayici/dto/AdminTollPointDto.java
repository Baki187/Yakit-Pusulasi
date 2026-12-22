package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

public record AdminTollPointDto(
    Long id,
    String name,
    /** 'bridge' | 'tunnel' */
    String type,
    BigDecimal latitude,
    BigDecimal longitude,
    Integer detectionRadiusM,
    BigDecimal priceTl,
    LocalDate tariffDate,
    boolean active,
    LocalDateTime updatedAt,
    AdminTollsResponseDto.UserRef updatedBy
) {}
