package com.yolhesaplayici.exception;

/** Yakıt kayıtlarından gerçek tüketim hesaplanamıyorsa fırlatılır → 409 Conflict */
public class RealConsumptionUnavailableException extends RuntimeException {
    public RealConsumptionUnavailableException() {
        super("Gerçek tüketim için yeterli \"depo doldu\" kaydı yok.");
    }
}
