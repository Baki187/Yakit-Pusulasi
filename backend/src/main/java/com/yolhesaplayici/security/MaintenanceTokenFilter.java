package com.yolhesaplayici.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.http.HttpStatus;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

/**
 * Bakım yolunu {@code X-Maintenance-Token} başlığıyla korur. Beklenen değer tanımsızsa yol tamamen kapalıdır.
 * Token loglanmaz ve hiçbir rol yetkisi vermez.
 *
 * {@code @Component} değildir: bean olsaydı servlet kapsayıcısı filtreyi bütün yollara uygulardı.
 */
public class MaintenanceTokenFilter extends OncePerRequestFilter {

    static final String HEADER = "X-Maintenance-Token";

    private final byte[] expectedToken;
    private final ObjectMapper objectMapper;

    public MaintenanceTokenFilter(String expectedToken, ObjectMapper objectMapper) {
        this.expectedToken = expectedToken == null || expectedToken.isBlank()
                ? null : expectedToken.getBytes(StandardCharsets.UTF_8);
        this.objectMapper = objectMapper;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response,
                                    FilterChain filterChain) throws ServletException, IOException {
        if (!isValid(request.getHeader(HEADER))) {
            RestAccessDeniedHandler.writeError(objectMapper, response, HttpStatus.UNAUTHORIZED,
                    "UNAUTHORIZED", "Bakım anahtarı geçersiz");
            return;
        }
        filterChain.doFilter(request, response);
    }

    private boolean isValid(String token) {
        return expectedToken != null && token != null
                && MessageDigest.isEqual(expectedToken, token.getBytes(StandardCharsets.UTF_8));
    }
}
