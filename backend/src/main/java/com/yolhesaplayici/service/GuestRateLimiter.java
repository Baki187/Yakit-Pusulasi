package com.yolhesaplayici.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.github.benmanes.caffeine.cache.Cache;
import com.github.benmanes.caffeine.cache.Caffeine;
import com.github.benmanes.caffeine.cache.Ticker;
import com.yolhesaplayici.security.RestAccessDeniedHandler;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.util.matcher.RequestMatcher;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.time.Duration;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * Misafirin hesaplama ve adres isteklerini IP başına dakikada sınırlar; girişli kullanıcıya uygulanmaz.
 * Sayaç bellek içidir, pencere IP'nin ilk isteğiyle başlar.
 *
 * {@code @Component} değildir: bean olsaydı servlet kapsayıcısı filtreyi güvenlik zinciri dışında da
 * kaydederdi. SecurityConfig içinde, JWT filtresinden sonra oluşturulur.
 */
@Slf4j
public class GuestRateLimiter extends OncePerRequestFilter {

    private static final Duration WINDOW = Duration.ofMinutes(1);
    private static final int MAX_KEYS = 100_000;

    private final int limitPerMinute;
    private final RequestMatcher limitedPaths;
    private final ClientIpResolver clientIpResolver;
    private final ObjectMapper objectMapper;
    private final Cache<String, AtomicInteger> counters;
    /** Son bir dakikada sınır aşımı loglanan istemciler; log yalnızca bellekte tutulan bu adresle seyreltilir. */
    private final Cache<String, Boolean> loggedClients;

    public GuestRateLimiter(int limitPerMinute, RequestMatcher limitedPaths,
                            ClientIpResolver clientIpResolver, ObjectMapper objectMapper) {
        this(limitPerMinute, limitedPaths, clientIpResolver, objectMapper, Ticker.systemTicker());
    }

    GuestRateLimiter(int limitPerMinute, RequestMatcher limitedPaths,
                     ClientIpResolver clientIpResolver, ObjectMapper objectMapper, Ticker ticker) {
        this.limitPerMinute = limitPerMinute;
        this.limitedPaths = limitedPaths;
        this.clientIpResolver = clientIpResolver;
        this.objectMapper = objectMapper;
        this.counters = Caffeine.newBuilder()
                .ticker(ticker)
                .expireAfterWrite(WINDOW)
                .maximumSize(MAX_KEYS)
                .build();
        this.loggedClients = Caffeine.newBuilder()
                .ticker(ticker)
                .expireAfterWrite(WINDOW)
                .maximumSize(MAX_KEYS)
                .build();
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        return !(SecurityContextHolder.getContext().getAuthentication() instanceof AnonymousAuthenticationToken)
                || !limitedPaths.matches(request);
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response,
                                    FilterChain filterChain) throws ServletException, IOException {
        // Sayaç yerinde artar, kayıt yeniden yazılmaz: pencere her istekle uzamaz
        String clientIp = clientIpResolver.resolve(request);
        int count = counters.get(clientIp, ip -> new AtomicInteger()).incrementAndGet();
        if (count > limitPerMinute) {
            logProxyChain(clientIp, request);
            RestAccessDeniedHandler.writeError(objectMapper, response, HttpStatus.TOO_MANY_REQUESTS,
                    "TOO_MANY_REQUESTS", "Çok fazla istek gönderildi, biraz sonra tekrar deneyin");
            return;
        }
        filterChain.doFilter(request, response);
    }

    /** Vekil sayısı ayarını doğrulamak için (docs/08-deployment.md Bölüm 5); IP adresi yazılmaz. */
    private void logProxyChain(String clientIp, HttpServletRequest request) {
        if (loggedClients.asMap().putIfAbsent(clientIp, Boolean.TRUE) == null) {
            log.warn("Misafir istek sınırı aşıldı; X-Forwarded-For öğe sayısı: {}",
                    clientIpResolver.forwardedCount(request));
        }
    }
}
