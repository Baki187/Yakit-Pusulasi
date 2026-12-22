package com.yolhesaplayici.dto;

import java.time.LocalDateTime;

public record NotificationResponseDto(
    Long id,
    /** 'fuel_price_change' | 'suggestion_approved' | 'suggestion_rejected' */
    String type,
    NotificationPayload payload,
    Boolean isRead,
    LocalDateTime createdAt,
    LocalDateTime readAt
) {}
