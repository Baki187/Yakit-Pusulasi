package com.yolhesaplayici.dto;

import java.time.LocalDateTime;

/** Yönetici görünümü. {@code submittedBy} ve {@code reviewedBy}, hesap silindiyse veya yoksa null'dır. */
public record AdminSuggestionDto(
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
    Long approvedTrimId,
    UserRef submittedBy,
    UserRef reviewedBy
) {
    /** E-posta bilerek yoktur. */
    public record UserRef(Long id, String displayName) {}
}
