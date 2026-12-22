package com.yolhesaplayici.exception;

import lombok.Getter;

/** Serviste denetlenen bir alan kuralı bozulduğunda fırlatılır → 400 Bad Request; yanıtta alanın adı bulunur */
@Getter
public class InvalidFieldException extends RuntimeException {

    /** İstekteki alan adı */
    private final String field;

    public InvalidFieldException(String field, String message) {
        super(message);
        this.field = field;
    }
}
