package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.RouteCalculation;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

@Repository
public interface RouteCalculationRepository extends JpaRepository<RouteCalculation, Long> {
}
