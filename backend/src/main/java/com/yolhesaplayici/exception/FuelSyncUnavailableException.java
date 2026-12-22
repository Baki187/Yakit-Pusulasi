package com.yolhesaplayici.exception;

/** Otomatik fiyat kaynağı kapalı (anahtar yok) veya ulaşılamıyor → 503 FUEL_SYNC_UNAVAILABLE */
public class FuelSyncUnavailableException extends RuntimeException {
    public FuelSyncUnavailableException() {
        super("Otomatik fiyat kaynağına şu an ulaşılamıyor");
    }
}
