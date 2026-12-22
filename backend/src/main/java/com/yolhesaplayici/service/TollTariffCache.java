package com.yolhesaplayici.service;

import com.github.benmanes.caffeine.cache.Cache;
import com.github.benmanes.caffeine.cache.Caffeine;
import com.yolhesaplayici.entity.TollPoint;
import com.yolhesaplayici.entity.TollRoad;
import com.yolhesaplayici.repository.TollPointRepository;
import com.yolhesaplayici.repository.TollRoadRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.time.Duration;
import java.util.List;

/** Aktif geçiş tarifelerini 10 dakika bellekte tutar. Tarife değişince {@link #evict()} çağrılmalıdır. */
@Component
@RequiredArgsConstructor
public class TollTariffCache {

    private static final Duration TTL = Duration.ofMinutes(10);
    private static final String KEY = "active";

    private final TollPointRepository tollPointRepository;
    private final TollRoadRepository tollRoadRepository;

    private final Cache<String, Tariffs> cache =
            Caffeine.newBuilder().expireAfterWrite(TTL).maximumSize(1).build();

    /** Ada göre sıralı aktif kayıtlar; ortak nesnelerdir, değiştirilmez. */
    public record Tariffs(List<TollPoint> points, List<TollRoad> roads) {}

    public Tariffs get() {
        return cache.get(KEY, key -> new Tariffs(
                List.copyOf(tollPointRepository.findByActiveTrueOrderByNameAsc()),
                List.copyOf(tollRoadRepository.findByActiveTrueOrderByNameAsc())));
    }

    /**
     * Açık bir işlem varsa işlem tamamlanınca temizler: daha erken temizlenseydi eşzamanlı bir hesaplama
     * eski tarifeyi yeniden önbelleğe alabilirdi.
     */
    public void evict() {
        if (!TransactionSynchronizationManager.isSynchronizationActive()) {
            cache.invalidateAll();
            return;
        }
        TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
            @Override
            public void afterCommit() {
                cache.invalidateAll();
            }
        });
    }
}
