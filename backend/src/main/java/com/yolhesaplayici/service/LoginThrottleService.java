package com.yolhesaplayici.service;

import com.github.benmanes.caffeine.cache.Cache;
import com.github.benmanes.caffeine.cache.Caffeine;
import com.github.benmanes.caffeine.cache.Ticker;
import com.yolhesaplayici.exception.TooManyRequestsException;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.time.Duration;

/**
 * Giriş denemesi sınırı: aynı e-posta için 5 başarısız denemeden sonra 15 dakika kilit.
 * Anahtar kırpılmış, küçük harfli e-postadır; istemcinin değiştirebildiği IP kullanılmaz.
 * Sayaç bellek içidir; uygulama yeniden başlayınca sıfırlanır.
 */
@Service
public class LoginThrottleService {

    private static final int MAX_FAILURES = 5;
    private static final Duration LOCK_DURATION = Duration.ofMinutes(15);
    private static final int MAX_KEYS = 100_000;

    /** Süre son başarısız denemeden itibaren sayılır; kilitliyken yeni deneme sayılmadığı için uzamaz. */
    private final Cache<String, Integer> failures;

    @Autowired
    public LoginThrottleService() {
        this(Ticker.systemTicker());
    }

    LoginThrottleService(Ticker ticker) {
        this.failures = Caffeine.newBuilder()
                .ticker(ticker)
                .expireAfterWrite(LOCK_DURATION)
                .maximumSize(MAX_KEYS)
                .build();
    }

    public void assertNotLocked(String key) {
        Integer count = failures.getIfPresent(key);
        if (count != null && count >= MAX_FAILURES) {
            throw new TooManyRequestsException();
        }
    }

    public void recordFailure(String key) {
        failures.asMap().merge(key, 1, Integer::sum);
    }

    public void reset(String key) {
        failures.invalidate(key);
    }
}
