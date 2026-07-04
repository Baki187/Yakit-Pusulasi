package com.yolhesaplayici.exception;

/** Kullanıcı 5 araç limitini aştığında fırlatılır → 409 Conflict */
public class VehicleLimitExceededException extends RuntimeException {
    public VehicleLimitExceededException() {
        super("Kullanıcı başına maksimum 5 araç kaydedilebilir.");
    }
}
