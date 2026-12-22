package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.util.List;

public record RouteLegDto(
    /** 'OUTBOUND' | 'RETURN' */
    String direction,
    BigDecimal distanceKm,
    BigDecimal cityKm,
    BigDecimal highwayKm,
    BigDecimal durationMin,
    /** L; aktif yakıt elektrikse kWh */
    BigDecimal fuelAmount,
    BigDecimal fuelCostTl,
    /** Yalnızca PHEV elektrik modu */
    BigDecimal electricKwh,
    /** Yalnızca PHEV elektrik modu */
    BigDecimal petrolL,
    /** [boylam, enlem] çiftleri, en çok 500 nokta */
    List<double[]> geometry
) {}
