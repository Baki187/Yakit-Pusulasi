package com.yolhesaplayici.dto;

import java.time.LocalDateTime;

public record AdminUserDetailDto(
    Long id,
    String email,
    String displayName,
    String role,
    String status,
    String preferredLanguage,
    String routeRetention,
    LocalDateTime createdAt,
    LocalDateTime updatedAt,
    LocalDateTime lastLoginAt,
    long vehicleCount
) {}
