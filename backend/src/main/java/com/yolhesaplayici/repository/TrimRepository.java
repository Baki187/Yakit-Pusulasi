package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.Trim;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface TrimRepository extends JpaRepository<Trim, Long> {
    List<Trim> findByModelIdOrderByYearDescTrimNameAsc(Long modelId);
}
