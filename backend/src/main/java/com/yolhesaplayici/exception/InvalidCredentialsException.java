package com.yolhesaplayici.exception;

/** E-posta kayıtlı değilse veya parola yanlışsa fırlatılır (hangisi olduğu belirtilmez) → 401 Unauthorized */
public class InvalidCredentialsException extends RuntimeException {
    public InvalidCredentialsException() {
        super("E-posta veya parola hatalı");
    }
}
