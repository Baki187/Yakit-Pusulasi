package com.yolhesaplayici.exception;

/** Kayıtta e-posta zaten kullanılıyorsa fırlatılır → 409 Conflict */
public class EmailAlreadyExistsException extends RuntimeException {
    public EmailAlreadyExistsException() {
        super("Bu e-posta ile zaten bir hesap var");
    }
}
