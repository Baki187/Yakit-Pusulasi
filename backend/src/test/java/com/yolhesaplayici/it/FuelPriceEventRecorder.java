package com.yolhesaplayici.it;

import com.yolhesaplayici.service.FuelPriceChangedEvent;
import org.springframework.boot.test.context.TestComponent;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;

import java.util.List;
import java.util.concurrent.CopyOnWriteArrayList;

/** Bildirim modülünün yerine geçer: commit edilen fiyat değişikliği olaylarını toplar. */
@TestComponent
class FuelPriceEventRecorder {

    private final List<FuelPriceChangedEvent> events = new CopyOnWriteArrayList<>();

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void onFuelPriceChanged(FuelPriceChangedEvent event) {
        events.add(event);
    }

    List<FuelPriceChangedEvent> events() {
        return List.copyOf(events);
    }

    void clear() {
        events.clear();
    }
}
