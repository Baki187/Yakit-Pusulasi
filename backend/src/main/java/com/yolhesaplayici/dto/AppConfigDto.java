package com.yolhesaplayici.dto;

/** Mobil uygulamanın kullandığı güncel sınırlar */
public record AppConfigDto(
    int maxVehiclesPerUser,
    int maxRouteStops
) {}
