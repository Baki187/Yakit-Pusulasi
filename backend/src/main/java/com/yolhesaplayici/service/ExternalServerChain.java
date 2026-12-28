package com.yolhesaplayici.service;

import lombok.extern.slf4j.Slf4j;
import org.springframework.core.NestedExceptionUtils;
import org.springframework.web.client.HttpStatusCodeException;
import org.springframework.web.client.RestClientException;

import java.net.URI;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;
import java.util.function.Function;
import java.util.function.LongSupplier;

/**
 * Aynı işi yapan dış sunucuların ortak kuralı: sırayla denenirler, yanıt vermeyen 10 dakika atlanır, her
 * sunucuya ayrı ayrı saniyede en çok 1 istek gider. İstek adresi ve istisna iletisi koordinat veya arama metni
 * içerebildiği için loglanmaz; yalnızca sunucu adı ve hatanın türü yazılır.
 */
@Slf4j
class ExternalServerChain<S extends ExternalServerChain.Server> {

    private static final long SKIP_NANOS = TimeUnit.MINUTES.toNanos(10);

    interface Server {
        String baseUrl();
    }

    /** Sunucu yanıt verdi ama yanıt kullanılamaz; sıradaki denenmelidir. Neden loglanır, veri içermemelidir. */
    static class UnusableReplyException extends RuntimeException {
        UnusableReplyException(String reason) {
            super(reason);
        }
    }

    private final String label;
    private final List<S> servers;
    private final ExternalCallThrottle throttle;
    private final LongSupplier nanoClock;
    /** Yanıt vermeyen sunucu → hatanın zamanı */
    private final Map<S, Long> failedAt = new ConcurrentHashMap<>();

    /** @param label logdaki ad, ör. "Rota servisi" */
    ExternalServerChain(String label, List<S> servers, ExternalCallThrottle throttle, LongSupplier nanoClock) {
        this.label = label;
        this.servers = List.copyOf(servers);
        this.throttle = throttle;
        this.nanoClock = nanoClock;
    }

    /**
     * İlk kullanılabilir yanıt; hiçbiri yanıt vermediyse veya istek sırası doluysa boş. {@code request}'in attığı
     * diğer istisnalar (rota yok, adres yok) geçerli yanıttır: sıradaki denenmez, istisna çağırana iletilir.
     */
    <T> Optional<T> firstReply(Function<S, T> request) {
        for (S server : candidates()) {
            if (!throttle.acquire(server.baseUrl())) {
                // Sunucunun hatası değildir: sunucu atlanmaz, sıradaki de denenmez
                logFailure(label, server.baseUrl(), "istek sırası dolu");
                return Optional.empty();
            }
            try {
                T reply = request.apply(server);
                failedAt.remove(server);
                return Optional.of(reply);
            } catch (UnusableReplyException ex) {
                markFailed(server, ex.getMessage());
            } catch (RestClientException ex) {
                markFailed(server, reasonOf(ex));
            } catch (RuntimeException ex) {
                failedAt.remove(server);
                throw ex;
            }
        }
        return Optional.empty();
    }

    /** Son 10 dakikada hata vermeyen sunucular; hepsi hata verdiyse tümü. */
    private List<S> candidates() {
        long now = nanoClock.getAsLong();
        List<S> available = servers.stream()
                .filter(server -> {
                    Long failed = failedAt.get(server);
                    return failed == null || now - failed >= SKIP_NANOS;
                })
                .toList();
        return available.isEmpty() ? servers : available;
    }

    private void markFailed(S server, String reason) {
        failedAt.put(server, nanoClock.getAsLong());
        logFailure(label, server.baseUrl(), reason);
    }

    static void logFailure(String label, String url, String reason) {
        log.warn("{} yanıt vermedi ({}): {}", label, URI.create(url).getHost(), reason);
    }

    /** HTTP kodu veya kök nedenin sınıf adı */
    static String reasonOf(RestClientException ex) {
        return ex instanceof HttpStatusCodeException http
                ? "HTTP " + http.getStatusCode().value()
                : ex.getClass().getSimpleName() + ", kök neden "
                        + NestedExceptionUtils.getMostSpecificCause(ex).getClass().getSimpleName();
    }
}
