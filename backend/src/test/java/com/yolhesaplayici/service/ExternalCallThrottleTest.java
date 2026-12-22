package com.yolhesaplayici.service;

import org.junit.jupiter.api.Test;

import java.time.Duration;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.atomic.AtomicLong;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class ExternalCallThrottleTest {

    private final AtomicLong nanos = new AtomicLong();
    private final List<Long> sleepsMs = new ArrayList<>();
    /** Uyku saati ilerletmez: aynı anda gelen istekler gibi davranır. */
    private final ExternalCallThrottle throttle = new ExternalCallThrottle(3000, nanos::get,
            duration -> sleepsMs.add(Duration.ofNanos(duration).toMillis()));

    @Test
    void simultaneousCallsAreSpacedOneSecondAndTooLongQueueIsRejected() {
        for (int i = 0; i < 4; i++) {
            assertTrue(throttle.acquire("osrm"));
        }
        assertEquals(List.of(1000L, 2000L, 3000L), sleepsMs);
        assertFalse(throttle.acquire("osrm")); // 4 sn beklemesi gerekirdi

        nanos.addAndGet(Duration.ofSeconds(1).toNanos());
        assertTrue(throttle.acquire("osrm")); // reddedilen istek sırada yer tutmaz
    }

    @Test
    void servicesHaveSeparateQueues() {
        assertTrue(throttle.acquire("osrm"));
        assertTrue(throttle.acquire("nominatim"));
        assertEquals(List.of(), sleepsMs);
    }

    @Test
    void callAfterIntervalDoesNotWait() {
        throttle.acquire("osrm");
        nanos.addAndGet(Duration.ofSeconds(1).toNanos());
        assertTrue(throttle.acquire("osrm"));
        assertEquals(List.of(), sleepsMs);
    }

    @Test
    void interruptedCallIsRejectedAndKeepsInterruptFlag() {
        ExternalCallThrottle interrupted = new ExternalCallThrottle(3000, nanos::get, duration -> {
            throw new InterruptedException();
        });
        interrupted.acquire("osrm");

        assertFalse(interrupted.acquire("osrm"));
        assertTrue(Thread.interrupted()); // bayrağı da temizler
    }
}
