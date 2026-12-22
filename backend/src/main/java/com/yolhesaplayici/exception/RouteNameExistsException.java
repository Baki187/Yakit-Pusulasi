package com.yolhesaplayici.exception;

/** Kullanıcının aynı adla (büyük/küçük harf duyarsız) kayıtlı rotası varsa fırlatılır → 409 Conflict */
public class RouteNameExistsException extends RuntimeException {
    public RouteNameExistsException() {
        super("Bu adla kayıtlı bir rotanız var.");
    }
}
