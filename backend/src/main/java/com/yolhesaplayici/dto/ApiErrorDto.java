package com.yolhesaplayici.dto;

import com.fasterxml.jackson.annotation.JsonInclude;

import java.time.LocalDateTime;
import java.util.List;

/** Tüm hata yanıtlarının standart gövdesi. {@code fields} yalnızca doğrulama hatasında JSON'a girer. */
@JsonInclude(JsonInclude.Include.NON_NULL)
public record ApiErrorDto(String error, String message, String timestamp, List<String> fields) {

    public ApiErrorDto(String error, String message, String timestamp) {
        this(error, message, timestamp, null);
    }

    public static ApiErrorDto of(String error, String message) {
        return new ApiErrorDto(error, message, LocalDateTime.now().toString());
    }

    public static ApiErrorDto of(String error, String message, List<String> fields) {
        return new ApiErrorDto(error, message, LocalDateTime.now().toString(), fields);
    }
}
