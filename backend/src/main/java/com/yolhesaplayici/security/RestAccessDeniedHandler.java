package com.yolhesaplayici.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.yolhesaplayici.dto.ApiErrorDto;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.web.access.AccessDeniedHandler;
import org.springframework.stereotype.Component;

import java.io.IOException;
import java.nio.charset.StandardCharsets;

/** Kimliği belli ama yetkisi olmayan istek → 403, standart hata JSON'u */
@Component
@RequiredArgsConstructor
public class RestAccessDeniedHandler implements AccessDeniedHandler {

    private final ObjectMapper objectMapper;

    @Override
    public void handle(HttpServletRequest request, HttpServletResponse response,
                       AccessDeniedException accessDeniedException) throws IOException {
        writeError(objectMapper, response, HttpStatus.FORBIDDEN, "FORBIDDEN", "Bu işlem için yetkiniz yok");
    }

    /** Filtrelerden GlobalExceptionHandler ile aynı biçimde JSON hata yazar. */
    public static void writeError(ObjectMapper objectMapper, HttpServletResponse response,
                           HttpStatus status, String error, String message) throws IOException {
        response.setStatus(status.value());
        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        response.setCharacterEncoding(StandardCharsets.UTF_8.name());
        objectMapper.writeValue(response.getWriter(), ApiErrorDto.of(error, message));
    }
}
