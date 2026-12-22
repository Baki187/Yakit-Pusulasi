package com.yolhesaplayici.exception;

/** Rota servisine ulaşılamıyor, zaman aşımı veya yoğunluk → 503 ROUTING_UNAVAILABLE */
public class RoutingUnavailableException extends RuntimeException {
    public RoutingUnavailableException() {
        super("Rota servisine şu an ulaşılamıyor");
    }
}
