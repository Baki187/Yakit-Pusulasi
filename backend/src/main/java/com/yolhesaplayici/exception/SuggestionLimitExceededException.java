package com.yolhesaplayici.exception;

/** Bekleyen öneri sınırı aşıldığında fırlatılır → 409 Conflict */
public class SuggestionLimitExceededException extends RuntimeException {
    public SuggestionLimitExceededException() {
        super("En fazla 5 bekleyen öneriniz olabilir.");
    }
}
