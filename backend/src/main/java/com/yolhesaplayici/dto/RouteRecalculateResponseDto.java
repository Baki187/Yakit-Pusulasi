package com.yolhesaplayici.dto;

import java.math.BigDecimal;

public record RouteRecalculateResponseDto(
    RouteCostResponseDto result,
    /** Rotada haftalık gün sayısı yoksa null */
    BigDecimal monthlyCostTl
) {}
