package com.yolhesaplayici.dto;

import java.math.BigDecimal;
import java.util.List;

public record RouteCostResponseDto(
    /** Gidiş, varsa dönüş */
    List<RouteLegDto> legs,
    BigDecimal totalDistanceKm,
    BigDecimal cityKm,
    BigDecimal highwayKm,
    BigDecimal durationMin,
    FuelUsageDto fuel,
    BigDecimal fuelCostTl,
    List<TollItemDto> tolls,
    BigDecimal tollCostTl,
    boolean tollsIncluded,
    /** Rota verisi eksik olduğu için otoyol ücretleri hesaplanamadıysa true */
    boolean tollsPartial,
    BigDecimal totalCostTl,
    int passengerCount,
    BigDecimal perPersonTl,
    BigDecimal co2Kg,
    /** Elektrikle gidilen kısım varsa 'TAILPIPE_ONLY', yoksa null */
    String co2Note,
    RouteVehicleSummaryDto vehicle
) {}
