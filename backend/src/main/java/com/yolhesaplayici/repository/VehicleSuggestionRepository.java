package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.VehicleSuggestion;
import jakarta.persistence.LockModeType;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface VehicleSuggestionRepository extends JpaRepository<VehicleSuggestion, Long> {

    long countByUserIdAndStatus(Long userId, String status);

    long countByStatus(String status);

    List<VehicleSuggestion> findByUserIdOrderBySubmittedAtDesc(Long userId);

    Page<VehicleSuggestion> findByStatus(String status, Pageable pageable);

    /** Satırı kilitler: aynı öneriyi aynı anda inceleyen iki yöneticiden ikincisi güncel durumu görür. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT s FROM VehicleSuggestion s WHERE s.id = :id")
    Optional<VehicleSuggestion> findByIdForUpdate(@Param("id") Long id);
}
