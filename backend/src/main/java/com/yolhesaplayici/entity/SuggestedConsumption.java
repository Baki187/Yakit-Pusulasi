package com.yolhesaplayici.entity;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

import java.math.BigDecimal;

/**
 * Önerideki tüketim verisi; {@code vehicle_suggestions.consumption_data} sütununda JSON olarak saklanır.
 * Alanlar tipli hâle gelmeden önce yazılmış satırlarda başka anahtarlar olabilir; bunlar yok sayılır.
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public record SuggestedConsumption(
    BigDecimal cityL100km,
    BigDecimal highwayL100km,
    BigDecimal electricKwh100km
) {}
