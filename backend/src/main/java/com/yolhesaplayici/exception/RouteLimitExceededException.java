package com.yolhesaplayici.exception;

/** Kullanıcı 50 rota sınırına ulaştığında fırlatılır → 409 Conflict */
public class RouteLimitExceededException extends RuntimeException {
    public RouteLimitExceededException() {
        super("En fazla 50 rota kaydedilebilir.");
    }
}
