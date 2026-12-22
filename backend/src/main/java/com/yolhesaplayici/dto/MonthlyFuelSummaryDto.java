package com.yolhesaplayici.dto;

import java.math.BigDecimal;

public record MonthlyFuelSummaryDto(
    /** 'YYYY-MM' */
    String month,
    /** Bütün yakıt türlerinin tutarı */
    BigDecimal totalCostTl,
    /** Yalnızca aracın aktif yakıt türü: litre ile kWh veya LPG ile benzin toplanmaz */
    BigDecimal totalAmount,
    int logCount
) {}
