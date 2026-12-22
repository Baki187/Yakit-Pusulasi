package com.yolhesaplayici.dto;

import java.math.BigDecimal;

/** Hesaplamada kullanılan araç ve etkin tüketim değerleri. */
public record RouteVehicleSummaryDto(
    /** Donanımla hesaplamada null */
    Long userVehicleId,
    Long trimId,
    String displayName,
    String engineFuelType,
    String activeFuelType,
    BigDecimal consumptionCity,
    BigDecimal consumptionHighway
) {}
