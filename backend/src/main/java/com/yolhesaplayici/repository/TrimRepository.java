package com.yolhesaplayici.repository;

import com.yolhesaplayici.dto.TrimSearchResultDto;
import com.yolhesaplayici.entity.Trim;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface TrimRepository extends JpaRepository<Trim, Long> {
    List<Trim> findByModelIdOrderByYearDescTrimNameAsc(Long modelId);

    /** {@code q} içindeki LIKE özel karakterleri çağıran tarafından '!' ile kaçırılır. */
    @Query("""
            SELECT new com.yolhesaplayici.dto.TrimSearchResultDto(
                t.id, b.name, m.name, t.trimName, t.year, t.engineFuelType)
            FROM Trim t JOIN t.model m JOIN m.brand b
            WHERE LOWER(b.name) LIKE LOWER(CONCAT('%', :q, '%')) ESCAPE '!'
               OR LOWER(m.name) LIKE LOWER(CONCAT('%', :q, '%')) ESCAPE '!'
               OR LOWER(CONCAT(b.name, ' ', m.name)) LIKE LOWER(CONCAT('%', :q, '%')) ESCAPE '!'
               OR LOWER(t.trimName) LIKE LOWER(CONCAT('%', :q, '%')) ESCAPE '!'
            ORDER BY b.name, m.name, t.year DESC, t.trimName, t.id
            """)
    List<TrimSearchResultDto> search(@Param("q") String q, Pageable pageable);
}
