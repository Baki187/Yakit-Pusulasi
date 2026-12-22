package com.yolhesaplayici.exception;

/** Adres servisine ulaşılamıyor, zaman aşımı veya yoğunluk → 503 GEOCODING_UNAVAILABLE */
public class GeocodingUnavailableException extends RuntimeException {
    public GeocodingUnavailableException() {
        super("Adres servisine şu an ulaşılamıyor");
    }
}
