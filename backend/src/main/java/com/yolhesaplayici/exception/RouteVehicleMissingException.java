package com.yolhesaplayici.exception;

/** Yeniden hesaplanacak rotanın aracı yoksa ve istekte araç verilmediyse fırlatılır → 409 Conflict */
public class RouteVehicleMissingException extends RuntimeException {
    public RouteVehicleMissingException() {
        super("Bu rotanın aracı yok; hesaplamak için bir araç seçin.");
    }
}
