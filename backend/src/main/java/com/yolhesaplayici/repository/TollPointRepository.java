package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.TollPoint;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;

/** Ad karşılaştırmalarının iki tarafı da veritabanında küçültülür; {@code name} kırpılmış gönderilir. */
@Repository
public interface TollPointRepository extends JpaRepository<TollPoint, Long> {
    List<TollPoint> findAllByOrderByNameAsc();

    List<TollPoint> findByActiveTrueOrderByNameAsc();

    @Query("SELECT COUNT(t) > 0 FROM TollPoint t WHERE LOWER(t.name) = LOWER(:name)")
    boolean existsByNameIgnoreCase(@Param("name") String name);

    @Query("SELECT COUNT(t) > 0 FROM TollPoint t WHERE LOWER(t.name) = LOWER(:name) AND t.id <> :id")
    boolean existsByNameIgnoreCaseAndIdNot(@Param("name") String name, @Param("id") Long id);
}
