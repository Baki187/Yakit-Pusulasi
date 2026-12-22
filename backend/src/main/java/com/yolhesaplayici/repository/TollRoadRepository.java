package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.TollRoad;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;

/** Ad karşılaştırmalarının iki tarafı da veritabanında küçültülür; {@code name} kırpılmış gönderilir. */
@Repository
public interface TollRoadRepository extends JpaRepository<TollRoad, Long> {
    List<TollRoad> findAllByOrderByNameAsc();

    List<TollRoad> findByActiveTrueOrderByNameAsc();

    @Query("SELECT COUNT(t) > 0 FROM TollRoad t WHERE LOWER(t.name) = LOWER(:name)")
    boolean existsByNameIgnoreCase(@Param("name") String name);

    @Query("SELECT COUNT(t) > 0 FROM TollRoad t WHERE LOWER(t.name) = LOWER(:name) AND t.id <> :id")
    boolean existsByNameIgnoreCaseAndIdNot(@Param("name") String name, @Param("id") Long id);
}
