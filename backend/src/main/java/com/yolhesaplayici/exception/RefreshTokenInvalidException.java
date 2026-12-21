package com.yolhesaplayici.exception;

/** Yenileme token'ı yoksa, iptalliyse veya süresi dolmuşsa fırlatılır → 401 Unauthorized */
public class RefreshTokenInvalidException extends RuntimeException {
    public RefreshTokenInvalidException() {
        super("Yenileme token'ı geçersiz");
    }
}
