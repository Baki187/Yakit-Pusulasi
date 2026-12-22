package com.yolhesaplayici.dto;

/** Adres arama, ters arama ve paylaşılan bağlantı sonucu. */
public record GeocodeResultDto(
    double lat,
    double lon,
    String name,
    String displayAddress,
    String city,
    String country
) {}
