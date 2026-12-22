package com.yolhesaplayici.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDateTime;

/** Bildirim tercihleri. Satır yoksa varsayılanlar geçerlidir. */
@Entity
@Table(name = "notification_preferences")
@Getter @Setter @NoArgsConstructor
public class NotificationPreference {

    /** Tercihin sahibi (users.id). */
    @Id
    @Column(name = "user_id")
    private Long userId;

    @Column(name = "fuel_price_alerts", nullable = false)
    private Boolean fuelPriceAlerts = true;

    @Column(name = "updated_at")
    private LocalDateTime updatedAt = LocalDateTime.now();
}
