package com.yolhesaplayici.exception;

/** Kullanıcı araç sınırına ulaştığında fırlatılır → 409 Conflict */
public class VehicleLimitExceededException extends RuntimeException {
    public VehicleLimitExceededException(int limit) {
        super("En fazla " + limit + " araç ekleyebilirsiniz");
    }
}
