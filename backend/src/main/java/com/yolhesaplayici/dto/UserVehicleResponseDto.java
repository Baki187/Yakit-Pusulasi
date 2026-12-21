package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public record UserVehicleResponseDto(
    Long id,
    TrimResponseDto trim,
    String nickname,
    String activeFuelType,
    BigDecimal customFuelPrice,
    Boolean isPrimary,
    LocalDateTime createdAt
) {}
