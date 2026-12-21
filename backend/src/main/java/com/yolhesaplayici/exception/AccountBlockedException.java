package com.yolhesaplayici.exception;

/** Engellenmiş hesap giriş yapmaya veya oturum yenilemeye çalıştığında fırlatılır → 403 Forbidden */
public class AccountBlockedException extends RuntimeException {
    public AccountBlockedException() {
        super("Hesap erişime kapatılmış");
    }
}
