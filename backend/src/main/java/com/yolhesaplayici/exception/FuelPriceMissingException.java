package com.yolhesaplayici.exception;

/** Yakıt türünün güncel fiyat kaydı yok → 422 FUEL_PRICE_MISSING */
public class FuelPriceMissingException extends RuntimeException {
    public FuelPriceMissingException() {
        super("Yakıt fiyatı bulunamadı; özel fiyat girebilirsiniz");
    }
}
