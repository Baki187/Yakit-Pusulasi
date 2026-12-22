package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.RouteCalculation;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;

@Repository
public interface RouteCalculationRepository extends JpaRepository<RouteCalculation, Long> {

    /** Eski istatistikleri siler (bakım görevi) */
    @Modifying
    @Transactional
    @Query("DELETE FROM RouteCalculation c WHERE c.createdAt < :before")
    int deleteCreatedBefore(@Param("before") LocalDateTime before);
}
