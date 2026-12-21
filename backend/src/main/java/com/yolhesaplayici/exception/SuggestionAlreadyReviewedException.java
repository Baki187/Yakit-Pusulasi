package com.yolhesaplayici.exception;

/** Zaten onaylanmış veya reddedilmiş öneri yeniden incelenirse fırlatılır → 409 Conflict */
public class SuggestionAlreadyReviewedException extends RuntimeException {
    public SuggestionAlreadyReviewedException() {
        super("Bu öneri zaten incelenmiş.");
    }
}
