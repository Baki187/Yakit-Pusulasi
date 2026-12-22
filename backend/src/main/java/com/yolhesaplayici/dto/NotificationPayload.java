package com.yolhesaplayici.dto;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonInclude;

import java.math.BigDecimal;

/**
 * Bildirimin verisi; {@code notifications.payload} sütununda ve yanıtta aynı biçimdedir. Hangi alanların dolu
 * olduğu türe bağlıdır; boş alanlar yazılmaz.
 */
@JsonInclude(JsonInclude.Include.NON_NULL)
@JsonIgnoreProperties(ignoreUnknown = true)
public record NotificationPayload(
    String fuelType,
    BigDecimal oldPrice,
    BigDecimal newPrice,
    String brandName,
    String modelName,
    Long trimId,
    String adminNote
) {}
