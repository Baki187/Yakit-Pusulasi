package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.Brand;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

/** Ad karşılaştırmalarının iki tarafı da veritabanında küçültülür; {@code name} kırpılmış gönderilir. */
@Repository
public interface BrandRepository extends JpaRepository<Brand, Long> {
    List<Brand> findAllByOrderByNameAsc();

    @Query("SELECT b FROM Brand b WHERE LOWER(TRIM(b.name)) = LOWER(:name)")
    Optional<Brand> findByNameIgnoreCase(@Param("name") String name);

    @Query("SELECT COUNT(b) > 0 FROM Brand b WHERE LOWER(TRIM(b.name)) = LOWER(:name)")
    boolean existsByNameIgnoreCase(@Param("name") String name);

    @Query("SELECT COUNT(b) > 0 FROM Brand b WHERE LOWER(TRIM(b.name)) = LOWER(:name) AND b.id <> :id")
    boolean existsByNameIgnoreCaseAndIdNot(@Param("name") String name, @Param("id") Long id);
}
