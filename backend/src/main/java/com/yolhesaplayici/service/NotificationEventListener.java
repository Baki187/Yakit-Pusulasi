package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.NotificationPayload;
import com.yolhesaplayici.entity.Notification;
import com.yolhesaplayici.repository.NotificationRepository;
import com.yolhesaplayici.repository.UserRepository;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Diğer modüllerin olaylarından bildirim üretir. Olayın işlemi tamamlandıktan sonra, ayrı işlemde yazar; hata
 * (commit hatası dahil) yalnızca loglanır. Bu yüzden işlem anotasyonla değil {@link TransactionTemplate} ile
 * açılır: anotasyonda commit hatası metodun dışında oluşur ve burada yakalanamaz.
 */
@Slf4j
@Component
public class NotificationEventListener {

    private final NotificationRepository notificationRepository;
    private final UserRepository userRepository;
    private final TransactionTemplate newTransaction;

    public NotificationEventListener(NotificationRepository notificationRepository,
                                     UserRepository userRepository,
                                     PlatformTransactionManager transactionManager) {
        this.notificationRepository = notificationRepository;
        this.userRepository = userRepository;
        this.newTransaction = new TransactionTemplate(transactionManager);
        this.newTransaction.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
    }

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void onFuelPriceChanged(FuelPriceChangedEvent event) {
        write("fuel_price_change", () -> notificationRepository.insertFuelPriceChange(
                event.fuelType(), event.oldPrice(), event.newPrice(), event.changedAt()));
    }

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void onSuggestionReviewed(SuggestionReviewedEvent event) {
        String type = event.approved() ? "suggestion_approved" : "suggestion_rejected";
        write(type, () -> {
            // Hesap, incelemeden hemen sonra silinmiş olabilir
            if (!userRepository.existsById(event.userId())) {
                return;
            }
            Notification notification = new Notification();
            notification.setUserId(event.userId());
            notification.setType(type);
            notification.setPayload(new NotificationPayload(null, null, null,
                    event.brandName(), event.modelName(), event.trimId(),
                    event.approved() ? null : event.adminNote()));
            notificationRepository.save(notification);
        });
    }

    private void write(String type, Runnable action) {
        try {
            newTransaction.executeWithoutResult(status -> action.run());
        } catch (RuntimeException ex) {
            log.warn("Bildirim yazılamadı ({}): {}", type, ex.getClass().getSimpleName());
        }
    }
}
