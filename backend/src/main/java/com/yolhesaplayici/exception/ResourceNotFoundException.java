package com.yolhesaplayici.exception;

/** Kaynak bulunamadığında fırlatılır → 404 Not Found */
public class ResourceNotFoundException extends RuntimeException {
    public ResourceNotFoundException(String message) {
        super(message);
    }
}
