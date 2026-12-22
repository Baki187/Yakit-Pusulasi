package com.yolhesaplayici.exception;

/** Aynı türde aynı adlı geçiş tarifesi varsa fırlatılır → 409 Conflict */
public class TollNameExistsException extends RuntimeException {
    public TollNameExistsException() {
        super("Bu adla bir tarife zaten var.");
    }
}
