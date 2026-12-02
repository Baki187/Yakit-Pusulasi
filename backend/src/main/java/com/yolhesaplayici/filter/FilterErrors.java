package com.yolhesaplayici.filter;

import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.time.LocalDateTime;

/** Filtrelerden GlobalExceptionHandler ile aynı biçimde JSON hata döndürür. */
final class FilterErrors {

    private FilterErrors() {}

    static void write(HttpServletResponse response, int status, String error, String message) throws IOException {
        response.setStatus(status);
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        response.getWriter().write(String.format(
                "{\"error\":\"%s\",\"message\":\"%s\",\"timestamp\":\"%s\"}",
                error, message.replace("\"", "'"), LocalDateTime.now()));
    }
}
