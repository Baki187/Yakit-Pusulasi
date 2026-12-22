package com.yolhesaplayici.service;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.TimeUnit;
import java.util.function.LongSupplier;

/**
 * Dış servis kotasını korur: her servise uygulama genelinde saniyede en çok bir istek.
 * Sırası {@code app.external-call.max-wait-ms} içinde gelmeyecek istek beklemeden reddedilir.
 */
@Component
public class ExternalCallThrottle {

    private static final long INTERVAL_NANOS = TimeUnit.SECONDS.toNanos(1);

    private final long maxWaitNanos;
    private final LongSupplier nanoClock;
    private final Sleeper sleeper;
    /** Servis adı → bir sonraki isteğin en erken zamanı */
    private final Map<String, Long> nextSlots = new HashMap<>();

    @FunctionalInterface
    interface Sleeper {
        void sleep(long nanos) throws InterruptedException;
    }

    @Autowired
    public ExternalCallThrottle(@Value("${app.external-call.max-wait-ms}") long maxWaitMs) {
        this(maxWaitMs, System::nanoTime, TimeUnit.NANOSECONDS::sleep);
    }

    ExternalCallThrottle(long maxWaitMs, LongSupplier nanoClock, Sleeper sleeper) {
        this.maxWaitNanos = TimeUnit.MILLISECONDS.toNanos(maxWaitMs);
        this.nanoClock = nanoClock;
        this.sleeper = sleeper;
    }

    /** İzin için gerekirse bekler. {@code false}: sıra çok uzun, istek gönderilmemelidir. */
    public boolean acquire(String service) {
        long wait = reserve(service);
        if (wait < 0) {
            return false;
        }
        if (wait == 0) {
            return true;
        }
        try {
            sleeper.sleep(wait); // kilit dışında: bekleyen istek diğer servisi durdurmaz
            return true;
        } catch (InterruptedException ex) {
            Thread.currentThread().interrupt();
            return false;
        }
    }

    /** Sıradaki yeri ayırır; beklenecek süreyi, sıra çok uzunsa -1 döndürür. */
    private synchronized long reserve(String service) {
        long now = nanoClock.getAsLong();
        long wait = Math.max(0, nextSlots.getOrDefault(service, now) - now);
        if (wait > maxWaitNanos) {
            return -1;
        }
        nextSlots.put(service, now + wait + INTERVAL_NANOS);
        return wait;
    }
}
