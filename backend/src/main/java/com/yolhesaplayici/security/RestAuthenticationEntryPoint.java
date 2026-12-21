package com.yolhesaplayici.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.stereotype.Component;

import java.io.IOException;

/** Kimliği doğrulanamayan istek → 401 (TOKEN_EXPIRED veya UNAUTHORIZED), standart hata JSON'u */
@Component
@RequiredArgsConstructor
public class RestAuthenticationEntryPoint implements AuthenticationEntryPoint {

    private final ObjectMapper objectMapper;

    @Override
    public void commence(HttpServletRequest request, HttpServletResponse response,
                         AuthenticationException authException) throws IOException {
        String error = "UNAUTHORIZED";
        String message = "Bu işlem için giriş yapmanız gerekiyor";
        if (authException instanceof InvalidTokenAuthException tokenException) {
            error = tokenException.getErrorCode();
            message = tokenException.getMessage();
        }
        RestAccessDeniedHandler.writeError(objectMapper, response, HttpStatus.UNAUTHORIZED, error, message);
    }
}
