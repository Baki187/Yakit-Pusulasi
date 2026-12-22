package com.yolhesaplayici.exception;

/** Noktalar arasında rota yok → 422 ROUTE_NOT_FOUND */
public class RouteNotFoundException extends RuntimeException {
    public RouteNotFoundException() {
        super("Bu noktalar arasında rota bulunamadı");
    }
}
