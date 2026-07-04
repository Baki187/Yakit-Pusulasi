package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.VehicleSuggestion;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface VehicleSuggestionRepository extends JpaRepository<VehicleSuggestion, Long> {
    List<VehicleSuggestion> findByStatusOrderBySubmittedAtAsc(String status);
}
