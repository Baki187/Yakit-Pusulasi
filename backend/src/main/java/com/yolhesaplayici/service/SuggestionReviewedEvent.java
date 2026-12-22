package com.yolhesaplayici.service;

/**
 * Araç önerisi onaylandı veya reddedildi. Transaction içinde yayınlanır; dinleyiciler
 * {@code @TransactionalEventListener(phase = AFTER_COMMIT)} kullanır.
 *
 * @param userId    öneriyi gönderen; hesabı silinmişse olay yayınlanmaz
 * @param brandName onayda katalogdaki ad, rette önerideki ad ({@code modelName} de böyledir)
 * @param trimId    onayda oluşan donanım; rette null
 */
public record SuggestionReviewedEvent(
    Long suggestionId,
    Long userId,
    boolean approved,
    String brandName,
    String modelName,
    Long trimId,
    String adminNote
) {}
