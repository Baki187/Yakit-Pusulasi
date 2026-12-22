package com.yolhesaplayici.dto;

/** {@code userVehicleId} gönderilmezse rotanın kendi aracı kullanılır. */
public record RouteRecalculateRequestDto(
    Long userVehicleId
) {}
