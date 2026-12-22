package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.RouteCalculation;
import com.yolhesaplayici.repository.RouteCalculationRepository;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class CalculationStatsServiceTest {

    private final RouteCalculationRepository repository = mock(RouteCalculationRepository.class);
    private final PlatformTransactionManager transactionManager = mock(PlatformTransactionManager.class);
    private final CalculationStatsService service = new CalculationStatsService(repository, transactionManager);

    @Test
    void savesInNewTransaction() {
        RouteCalculation calculation = new RouteCalculation();
        service.record(calculation);

        verify(transactionManager).getTransaction(argThat(definition ->
                definition.getPropagationBehavior() == TransactionDefinition.PROPAGATION_REQUIRES_NEW));
        verify(repository).save(calculation);
        verify(transactionManager).commit(any());
    }

    @Test
    void failureDoesNotReachCaller() {
        when(repository.save(any())).thenThrow(new DataIntegrityViolationException("ayrıntı"));
        assertDoesNotThrow(() -> service.record(new RouteCalculation()));
        verify(transactionManager).rollback(any());
    }
}
