package com.yolhesaplayici.exception;

import lombok.Getter;

/** Oturum açmış kullanıcının parola doğrulaması başarısızsa fırlatılır → 400 Bad Request (401 oturum sorunudur) */
@Getter
public class WrongPasswordException extends RuntimeException {

    /** Hatalı parolanın istekteki alan adı */
    private final String field;

    public WrongPasswordException(String field) {
        super("Parola hatalı");
        this.field = field;
    }
}
