package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.Notification;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Optional;

@Repository
public interface NotificationRepository extends JpaRepository<Notification, Long> {

    Page<Notification> findByUserId(Long userId, Pageable pageable);

    Optional<Notification> findByIdAndUserId(Long id, Long userId);

    long countByUserIdAndIsReadFalse(Long userId);

    @Modifying
    @Query("UPDATE Notification n SET n.isRead = true, n.readAt = :now WHERE n.userId = :userId AND n.isRead = false")
    void markAllRead(@Param("userId") Long userId, @Param("now") LocalDateTime now);

    /**
     * Fiyatı değişen yakıtı kullanan, engelli olmayan ve fiyat bildirimi açık her kullanıcıya bir bildirim yazar.
     * Tercih satırı yoksa bildirim açıktır.
     */
    @Modifying
    @Query(value = """
            INSERT INTO notifications (user_id, type, payload, created_at)
            SELECT DISTINCT u.id, 'fuel_price_change',
                   jsonb_build_object('fuelType', CAST(:fuelType AS TEXT),
                                      'oldPrice', CAST(:oldPrice AS NUMERIC),
                                      'newPrice', CAST(:newPrice AS NUMERIC)),
                   CAST(:createdAt AS TIMESTAMP)
            FROM user_vehicles v
            JOIN users u ON u.id = v.user_id
            LEFT JOIN notification_preferences p ON p.user_id = u.id
            WHERE v.active_fuel_type = :fuelType
              AND u.status = 'active'
              AND COALESCE(p.fuel_price_alerts, TRUE)
            """, nativeQuery = true)
    void insertFuelPriceChange(@Param("fuelType") String fuelType,
                               @Param("oldPrice") BigDecimal oldPrice,
                               @Param("newPrice") BigDecimal newPrice,
                               @Param("createdAt") LocalDateTime createdAt);

    /** Eski bildirimleri siler (bakım görevi) */
    @Modifying
    @Transactional
    @Query("DELETE FROM Notification n WHERE n.createdAt < :before")
    int deleteCreatedBefore(@Param("before") LocalDateTime before);
}
