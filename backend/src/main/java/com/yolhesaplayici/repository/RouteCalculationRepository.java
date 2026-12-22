package com.yolhesaplayici.repository;

import com.yolhesaplayici.dto.DailyCountDto;
import com.yolhesaplayici.dto.TopVehicleDto;
import com.yolhesaplayici.entity.RouteCalculation;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

@Repository
public interface RouteCalculationRepository extends JpaRepository<RouteCalculation, Long> {

    /** Günlük hesaplama sayıları; hesaplaması olmayan gün dönmez. {@code until} dahil değildir. */
    @Query("""
            SELECT new com.yolhesaplayici.dto.DailyCountDto(CAST(c.createdAt AS LocalDate), COUNT(c))
            FROM RouteCalculation c
            WHERE c.createdAt >= :since AND c.createdAt < :until
            GROUP BY CAST(c.createdAt AS LocalDate)
            """)
    List<DailyCountDto> countByDay(@Param("since") LocalDateTime since, @Param("until") LocalDateTime until);

    /** En çok hesaplanan donanımlar; eşitlikte ada göre. Donanımı silinmiş kayıtlar girmez. */
    @Query("""
            SELECT new com.yolhesaplayici.dto.TopVehicleDto(t.id, b.name, m.name, t.trimName, t.year, COUNT(c))
            FROM RouteCalculation c
            JOIN Trim t ON t.id = c.trimId
            JOIN t.model m
            JOIN m.brand b
            WHERE c.createdAt >= :since AND c.createdAt < :until
            GROUP BY t.id, b.name, m.name, t.trimName, t.year
            ORDER BY COUNT(c) DESC, b.name, m.name, t.trimName, t.year, t.id
            """)
    List<TopVehicleDto> findTopVehicles(@Param("since") LocalDateTime since, @Param("until") LocalDateTime until,
                                        Pageable pageable);

    /** Eski istatistikleri siler (bakım görevi) */
    @Modifying
    @Transactional
    @Query("DELETE FROM RouteCalculation c WHERE c.createdAt < :before")
    int deleteCreatedBefore(@Param("before") LocalDateTime before);
}
