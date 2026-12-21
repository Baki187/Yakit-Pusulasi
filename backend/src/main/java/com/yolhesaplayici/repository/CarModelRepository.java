package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.CarModel;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

/** Ad karşılaştırmalarının iki tarafı da veritabanında küçültülür; {@code name} kırpılmış gönderilir. */
@Repository
public interface CarModelRepository extends JpaRepository<CarModel, Long> {
    List<CarModel> findByBrandIdOrderByNameAsc(Long brandId);

    @Query("SELECT m FROM CarModel m WHERE m.brand.id = :brandId AND LOWER(TRIM(m.name)) = LOWER(:name)")
    Optional<CarModel> findByBrandIdAndNameIgnoreCase(@Param("brandId") Long brandId, @Param("name") String name);

    @Query("SELECT COUNT(m) > 0 FROM CarModel m WHERE m.brand.id = :brandId AND LOWER(TRIM(m.name)) = LOWER(:name)")
    boolean existsByBrandIdAndNameIgnoreCase(@Param("brandId") Long brandId, @Param("name") String name);

    @Query("""
            SELECT COUNT(m) > 0 FROM CarModel m
            WHERE m.brand.id = :brandId AND LOWER(TRIM(m.name)) = LOWER(:name) AND m.id <> :id
            """)
    boolean existsByBrandIdAndNameIgnoreCaseAndIdNot(@Param("brandId") Long brandId, @Param("name") String name,
                                                     @Param("id") Long id);
}
