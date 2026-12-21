package com.yolhesaplayici.exception;

/**
 * Kullanıcı aracında kullanılan katalog kaydı silinmek veya donanımın yakıt türü değiştirilmek istenirse
 * fırlatılır → 409 Conflict
 */
public class CatalogInUseException extends RuntimeException {
    public CatalogInUseException() {
        super("Bu kayıt kullanıcı araçlarında kullanıldığı için silinemez.");
    }

    public CatalogInUseException(String message) {
        super(message);
    }
}
