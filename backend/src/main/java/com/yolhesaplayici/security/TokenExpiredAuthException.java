package com.yolhesaplayici.security;

/** Erişim token'ının süresi dolmuş → 401 TOKEN_EXPIRED */
public class TokenExpiredAuthException extends InvalidTokenAuthException {

    public TokenExpiredAuthException() {
        super("TOKEN_EXPIRED", "Erişim token'ının süresi doldu");
    }
}
