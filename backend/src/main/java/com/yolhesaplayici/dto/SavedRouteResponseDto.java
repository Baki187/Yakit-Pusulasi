package com.yolhesaplayici.dto;

import java.time.LocalDateTime;
import java.util.List;

public record SavedRouteResponseDto(
    Long id,
    String name,
    GeoPointDto origin,
    List<GeoPointDto> stops,
    GeoPointDto destination,
    Long userVehicleId,
    /** Araç seçilmediyse veya silindiyse null */
    VehicleRef vehicle,
    boolean roundTrip,
    int passengerCount,
    Integer daysPerWeek,
    LocalDateTime createdAt,
    LocalDateTime updatedAt,
    LocalDateTime lastUsedAt,
    /** Saklama süresi sınırsızsa null */
    LocalDateTime expiresAt
) {
    public record VehicleRef(Long userVehicleId, String displayName) {}
}
