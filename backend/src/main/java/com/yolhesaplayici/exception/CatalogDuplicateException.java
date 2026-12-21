package com.yolhesaplayici.exception;

/** Aynı adlı marka veya aynı markada aynı adlı model varsa fırlatılır → 409 Conflict */
public class CatalogDuplicateException extends RuntimeException {
    public CatalogDuplicateException() {
        super("Bu adla bir kayıt zaten var.");
    }
}
