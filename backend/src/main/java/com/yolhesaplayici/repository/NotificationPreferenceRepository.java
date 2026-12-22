package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.NotificationPreference;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;

@Repository
public interface NotificationPreferenceRepository extends JpaRepository<NotificationPreference, Long> {

    /** Satırı oluşturur veya günceller; eşzamanlı iki ilk kayıt çakışmaz. */
    @Modifying
    @Query(value = """
            INSERT INTO notification_preferences (user_id, fuel_price_alerts, updated_at)
            VALUES (:userId, :fuelPriceAlerts, :now)
            ON CONFLICT (user_id) DO UPDATE
                SET fuel_price_alerts = EXCLUDED.fuel_price_alerts, updated_at = EXCLUDED.updated_at
            """, nativeQuery = true)
    void upsert(@Param("userId") Long userId, @Param("fuelPriceAlerts") boolean fuelPriceAlerts,
                @Param("now") LocalDateTime now);
}
