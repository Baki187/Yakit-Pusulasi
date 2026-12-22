package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.FuelLog;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

@Repository
public interface FuelLogRepository extends JpaRepository<FuelLog, Long> {

    Optional<FuelLog> findByIdAndUserId(Long id, Long userId);

    Page<FuelLog> findByUserIdAndFueledAtBetween(Long userId, LocalDate from, LocalDate to, Pageable pageable);

    Page<FuelLog> findByUserIdAndUserVehicleIdAndFueledAtBetween(
            Long userId, Long userVehicleId, LocalDate from, LocalDate to, Pageable pageable);

    List<FuelLog> findByUserVehicleId(Long userVehicleId);

    /** Kayıttan önceki alımların en yüksek km değeri. Aynı tarihte sıra, oluşturulma sırasıdır (id). */
    @Query("""
            SELECT max(l.odometerKm) FROM FuelLog l
            WHERE l.userVehicleId = :vehicleId AND l.id <> :id
              AND (l.fueledAt < :date OR (l.fueledAt = :date AND l.id < :id))
            """)
    Integer maxOdometerBefore(@Param("vehicleId") Long vehicleId, @Param("date") LocalDate date, @Param("id") Long id);

    /**
     * Kayıttan sonraki alımların en düşük km değeri. {@code min} küçük harfle yazılır: Hibernate fonksiyon adını
     * sistem diline göre küçültür, Türkçe sistemde {@code MIN} bozulurdu ("mın").
     */
    @Query("""
            SELECT min(l.odometerKm) FROM FuelLog l
            WHERE l.userVehicleId = :vehicleId AND l.id <> :id
              AND (l.fueledAt > :date OR (l.fueledAt = :date AND l.id > :id))
            """)
    Integer minOdometerAfter(@Param("vehicleId") Long vehicleId, @Param("date") LocalDate date, @Param("id") Long id);
}
