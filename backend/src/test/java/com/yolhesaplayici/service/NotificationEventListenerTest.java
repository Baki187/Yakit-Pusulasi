package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.Notification;
import com.yolhesaplayici.repository.NotificationRepository;
import com.yolhesaplayici.repository.UserRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.UnexpectedRollbackException;

import java.math.BigDecimal;
import java.time.LocalDateTime;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(OutputCaptureExtension.class)
class NotificationEventListenerTest {

    private static final LocalDateTime CHANGED_AT = LocalDateTime.of(2026, 12, 22, 10, 0);
    private static final FuelPriceChangedEvent PRICE_EVENT = new FuelPriceChangedEvent(
            "petrol", new BigDecimal("42.000"), new BigDecimal("45.200"), CHANGED_AT);

    private final NotificationRepository notifications = mock(NotificationRepository.class);
    private final UserRepository users = mock(UserRepository.class);
    private final PlatformTransactionManager transactionManager = mock(PlatformTransactionManager.class);
    private final NotificationEventListener listener =
            new NotificationEventListener(notifications, users, transactionManager);

    @Test
    void fuelPriceChangeIsWrittenInNewTransaction() {
        listener.onFuelPriceChanged(PRICE_EVENT);

        verify(transactionManager).getTransaction(argThat(definition ->
                definition.getPropagationBehavior() == TransactionDefinition.PROPAGATION_REQUIRES_NEW));
        verify(notifications).insertFuelPriceChange(
                "petrol", new BigDecimal("42.000"), new BigDecimal("45.200"), CHANGED_AT);
        verify(transactionManager).commit(any());
    }

    @Test
    void writeFailureIsSwallowedAndLoggedWithoutDetails(CapturedOutput output) {
        doThrow(new DataIntegrityViolationException("gizli ayrıntı"))
                .when(notifications).insertFuelPriceChange(any(), any(), any(), any());

        assertDoesNotThrow(() -> listener.onFuelPriceChanged(PRICE_EVENT));

        verify(transactionManager).rollback(any());
        assertTrue(output.getAll().contains("WARN"));
        assertTrue(output.getAll().contains("DataIntegrityViolationException"));
        assertFalse(output.getAll().contains("gizli ayrıntı"));
    }

    @Test
    void commitFailureIsSwallowedAndLoggedWithoutUserData(CapturedOutput output) {
        when(users.existsById(7L)).thenReturn(true);
        doThrow(new UnexpectedRollbackException("gizli ayrıntı")).when(transactionManager).commit(any());

        assertDoesNotThrow(() -> listener.onSuggestionReviewed(reviewed(false)));

        assertTrue(output.getAll().contains("UnexpectedRollbackException"));
        assertFalse(output.getAll().contains("gizli ayrıntı"));
        assertFalse(output.getAll().contains("Yönetici notu"));
    }

    @Test
    void rejectionCarriesNoteAndApprovalCarriesTrim() {
        when(users.existsById(7L)).thenReturn(true);

        listener.onSuggestionReviewed(reviewed(false));
        listener.onSuggestionReviewed(reviewed(true));

        ArgumentCaptor<Notification> saved = ArgumentCaptor.forClass(Notification.class);
        verify(notifications, times(2)).save(saved.capture());
        Notification rejected = saved.getAllValues().get(0);
        assertEquals(7L, rejected.getUserId());
        assertEquals("suggestion_rejected", rejected.getType());
        assertEquals("Yönetici notu", rejected.getPayload().adminNote());
        assertNull(rejected.getPayload().trimId());
        Notification approved = saved.getAllValues().get(1);
        assertEquals("suggestion_approved", approved.getType());
        assertEquals(9L, approved.getPayload().trimId());
        assertNull(approved.getPayload().adminNote());
    }

    @Test
    void deletedAccountGetsNoNotification() {
        listener.onSuggestionReviewed(reviewed(true));

        verify(notifications, never()).save(any());
    }

    private static SuggestionReviewedEvent reviewed(boolean approved) {
        return new SuggestionReviewedEvent(3L, 7L, approved, "Ford", "Focus", approved ? 9L : null, "Yönetici notu");
    }
}
