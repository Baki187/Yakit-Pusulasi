package com.yolhesaplayici.dto;

import java.time.LocalDateTime;

public record AuditLogDto(
    Long id,
    String action,
    /** Otomatik işlemde veya hesap silindiyse null */
    Long actorUserId,
    String actorName,
    String targetType,
    String targetId,
    /** Kullanıcı hedefinde güncel görünen ad (hesap silindiyse null), diğerlerinde kayıttaki ad */
    String targetName,
    AuditDetails details,
    LocalDateTime createdAt
) {}
