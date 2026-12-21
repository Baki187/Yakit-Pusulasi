package com.yolhesaplayici.exception;

/** Deneme sınırı aşıldığında fırlatılır → 429 Too Many Requests */
public class TooManyRequestsException extends RuntimeException {
    public TooManyRequestsException() {
        super("Çok fazla deneme yapıldı, daha sonra tekrar dene");
    }
}
