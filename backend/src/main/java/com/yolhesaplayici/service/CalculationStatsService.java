package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.RouteCalculation;
import com.yolhesaplayici.repository.RouteCalculationRepository;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionTemplate;

/** Hesaplama istatistiği kaydı (FR-CALC-10). Konum bilgisi almaz ve yazmaz. */
@Slf4j
@Service
public class CalculationStatsService {

    private final RouteCalculationRepository routeCalculationRepository;
    private final TransactionTemplate newTransaction;

    public CalculationStatsService(RouteCalculationRepository routeCalculationRepository,
                                   PlatformTransactionManager transactionManager) {
        this.routeCalculationRepository = routeCalculationRepository;
        this.newTransaction = new TransactionTemplate(transactionManager);
        this.newTransaction.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
    }

    /** Ayrı işlemde yazar; hata (commit hatası dahil) yalnızca loglanır, hesaplama yanıtını engellemez. */
    public void record(RouteCalculation calculation) {
        try {
            newTransaction.executeWithoutResult(status -> routeCalculationRepository.save(calculation));
        } catch (RuntimeException ex) {
            log.warn("Hesaplama istatistiği kaydedilemedi: {}", ex.getClass().getSimpleName());
        }
    }
}
