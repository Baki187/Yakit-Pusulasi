package com.yolhesaplayici.filter;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

/**
 * /api/admin/* endpoint'lerini korur.
 * İstek "X-Admin-Key" header'ında admin.api-key (ADMIN_API_KEY) değerini göndermelidir.
 * Anahtar tanımlı değilse admin endpoint'leri tamamen kapalıdır.
 */
@Slf4j
@Component
public class AdminKeyFilter extends OncePerRequestFilter {

    public static final String ADMIN_KEY_HEADER = "X-Admin-Key";

    private final String adminApiKey;

    public AdminKeyFilter(@Value("${admin.api-key:}") String adminApiKey) {
        this.adminApiKey = adminApiKey == null ? "" : adminApiKey.trim();
        if (this.adminApiKey.isEmpty()) {
            log.warn("ADMIN_API_KEY tanımlı değil: /api/admin/* endpoint'leri kapalı.");
        }
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        return !request.getRequestURI().startsWith("/api/admin")
                || "OPTIONS".equalsIgnoreCase(request.getMethod()); // CORS preflight
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain filterChain)
            throws ServletException, IOException {

        if (adminApiKey.isEmpty()) {
            FilterErrors.write(response, HttpServletResponse.SC_SERVICE_UNAVAILABLE,
                    "ADMIN_DISABLED", "Admin API kapalı (ADMIN_API_KEY tanımlı değil)");
            return;
        }

        String provided = request.getHeader(ADMIN_KEY_HEADER);
        if (provided == null || !constantTimeEquals(provided.trim(), adminApiKey)) {
            log.warn("Geçersiz admin anahtarıyla istek: {} {} ({})",
                    request.getMethod(), request.getRequestURI(), request.getRemoteAddr());
            FilterErrors.write(response, HttpServletResponse.SC_UNAUTHORIZED,
                    "UNAUTHORIZED", "Geçersiz veya eksik admin anahtarı");
            return;
        }

        filterChain.doFilter(request, response);
    }

    private static boolean constantTimeEquals(String a, String b) {
        return MessageDigest.isEqual(a.getBytes(StandardCharsets.UTF_8), b.getBytes(StandardCharsets.UTF_8));
    }
}
