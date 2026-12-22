package com.yolhesaplayici.dto;

import java.time.LocalDateTime;

/** Rota listesindeki satır */
public record SavedRouteSummaryDto(
    Long id,
    String name,
    String originLabel,
    String destinationLabel,
    int stopCount,
    /** Araç seçilmediyse veya silindiyse null */
    String vehicleName,
    boolean roundTrip,
    Integer daysPerWeek,
    LocalDateTime lastUsedAt,
    /** Saklama süresi sınırsızsa null */
    LocalDateTime expiresAt
) {}
