package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.AuditLog;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;

@Repository
public interface AuditLogRepository extends JpaRepository<AuditLog, Long> {

    /** Boş {@code action} filtre yok demektir; null gönderilmez. {@code until} dahil değildir. */
    @Query("""
            SELECT a FROM AuditLog a
            WHERE (:action = '' OR a.action = :action)
              AND a.createdAt >= :since AND a.createdAt < :until
            """)
    Page<AuditLog> search(@Param("action") String action, @Param("since") LocalDateTime since,
                          @Param("until") LocalDateTime until, Pageable pageable);

    /** Eski kayıtları siler (bakım görevi) */
    @Modifying
    @Transactional
    @Query("DELETE FROM AuditLog a WHERE a.createdAt < :before")
    int deleteCreatedBefore(@Param("before") LocalDateTime before);
}
