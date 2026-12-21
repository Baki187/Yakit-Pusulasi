package com.yolhesaplayici.service;

import com.yolhesaplayici.exception.TooManyRequestsException;
import org.junit.jupiter.api.Test;

import java.time.Duration;
import java.util.concurrent.atomic.AtomicLong;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;

class LoginThrottleServiceTest {

    private static final String KEY = "ali@example.com";

    private final AtomicLong nanos = new AtomicLong();
    private final LoginThrottleService service = new LoginThrottleService(nanos::get);

    @Test
    void locksOnFifthFailure() {
        fail(KEY, 4);
        assertDoesNotThrow(() -> service.assertNotLocked(KEY));

        fail(KEY, 1);
        assertThrows(TooManyRequestsException.class, () -> service.assertNotLocked(KEY));
    }

    @Test
    void unlocksAfterFifteenMinutes() {
        fail(KEY, 5);

        nanos.addAndGet(Duration.ofMinutes(15).minusSeconds(1).toNanos());
        assertThrows(TooManyRequestsException.class, () -> service.assertNotLocked(KEY));

        nanos.addAndGet(Duration.ofSeconds(1).toNanos());
        assertDoesNotThrow(() -> service.assertNotLocked(KEY));
    }

    @Test
    void resetClearsCounter() {
        fail(KEY, 4);
        service.reset(KEY);
        fail(KEY, 4);

        assertDoesNotThrow(() -> service.assertNotLocked(KEY));
    }

    @Test
    void differentEmailIsCountedSeparately() {
        fail(KEY, 5);

        assertDoesNotThrow(() -> service.assertNotLocked("veli@example.com"));
    }

    private void fail(String key, int times) {
        for (int i = 0; i < times; i++) {
            service.recordFailure(key);
        }
    }
}
