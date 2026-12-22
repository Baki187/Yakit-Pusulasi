package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.SavedRoute;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Repository
public interface SavedRouteRepository extends JpaRepository<SavedRoute, Long> {

    /** Ada göre büyük/küçük harf duyarsız arama; boş {@code q} hepsini döndürür. */
    @Query("""
            SELECT r FROM SavedRoute r
            LEFT JOIN FETCH r.userVehicle v LEFT JOIN FETCH v.trim t
            LEFT JOIN FETCH t.model m LEFT JOIN FETCH m.brand
            WHERE r.userId = :userId AND LOCATE(LOWER(:q), LOWER(r.name)) > 0
            ORDER BY r.lastUsedAt DESC, r.id DESC
            """)
    List<SavedRoute> search(@Param("userId") Long userId, @Param("q") String q);

    /** Rota, durakları ve aracıyla birlikte; başkasının rotası bulunmaz. */
    @Query("""
            SELECT r FROM SavedRoute r LEFT JOIN FETCH r.stops LEFT JOIN FETCH r.userVehicle
            WHERE r.id = :id AND r.userId = :userId
            """)
    Optional<SavedRoute> findOwned(@Param("id") Long id, @Param("userId") Long userId);

    long countByUserId(Long userId);

    boolean existsByUserIdAndNameIgnoreCase(Long userId, String name);

    boolean existsByUserIdAndNameIgnoreCaseAndIdNot(Long userId, String name, Long id);

    @Modifying
    @Transactional
    @Query("UPDATE SavedRoute r SET r.lastUsedAt = :now WHERE r.id = :id")
    void touch(@Param("id") Long id, @Param("now") LocalDateTime now);

    /**
     * Sahibinin saklama süresi dolan rotaları siler; 'unlimited' için CASE sonucu NULL'dır, satır kalır.
     * Süreler SavedRouteService.expiresAt ile aynıdır.
     */
    @Modifying
    @Transactional
    @Query(value = """
            DELETE FROM saved_routes r USING users u
            WHERE u.id = r.user_id
              AND r.last_used_at + CASE u.route_retention
                      WHEN '1m' THEN INTERVAL '1 month'
                      WHEN '3m' THEN INTERVAL '3 months'
                      WHEN '12m' THEN INTERVAL '12 months'
                  END <= CAST(:now AS TIMESTAMP)
            """, nativeQuery = true)
    int deleteExpired(@Param("now") LocalDateTime now);
}
