package com.yolhesaplayici.security;

import org.springframework.security.core.AuthenticationException;

/** Erişim token'ının imzası veya biçimi geçersiz → 401 UNAUTHORIZED */
public class InvalidTokenAuthException extends AuthenticationException {

    private final String errorCode;

    public InvalidTokenAuthException() {
        this("UNAUTHORIZED", "Geçersiz erişim token'ı");
    }

    protected InvalidTokenAuthException(String errorCode, String message) {
        super(message);
        this.errorCode = errorCode;
    }

    public String getErrorCode() {
        return errorCode;
    }
}
