package com.yolhesaplayici.dto;

import java.time.LocalDateTime;

public record AdminUserSummaryDto(
    Long id,
    String email,
    String displayName,
    String role,
    String status,
    LocalDateTime createdAt,
    LocalDateTime lastLoginAt
) {}
