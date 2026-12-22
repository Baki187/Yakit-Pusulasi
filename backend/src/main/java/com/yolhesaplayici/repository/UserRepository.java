package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.User;
import jakarta.persistence.LockModeType;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.Optional;

@Repository
public interface UserRepository extends JpaRepository<User, Long> {

    Optional<User> findByEmailIgnoreCase(String email);

    /** Kullanıcı satırını kilitler: aynı kullanıcının eşzamanlı istekleri sayı ve ad kurallarını aşamaz. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<User> findWithLockById(Long id);

    boolean existsByEmailIgnoreCase(String email);

    long countByRoles_Code(String code);

    long countByStatus(String status);

    long countByCreatedAtGreaterThanEqual(LocalDateTime since);

    /**
     * Boş metin filtre yok demektir; null gönderilmez (PostgreSQL null parametrenin türünü çıkaramaz).
     * {@code q} içindeki LIKE özel karakterleri çağıran tarafından '!' ile kaçırılır.
     */
    @Query("""
            SELECT u FROM User u
            WHERE (:q = '' OR LOWER(u.email) LIKE LOWER(CONCAT('%', :q, '%')) ESCAPE '!'
                           OR LOWER(u.displayName) LIKE LOWER(CONCAT('%', :q, '%')) ESCAPE '!')
              AND (:status = '' OR u.status = :status)
            """)
    Page<User> search(@Param("q") String q, @Param("status") String status, Pageable pageable);

    /** Oturumdaki değişiklikler önce yazılır, sonra oturum boşaltılır: roller yeniden okunmalıdır. */
    @Modifying(flushAutomatically = true, clearAutomatically = true)
    @Query(value = "DELETE FROM user_roles WHERE user_id = :userId", nativeQuery = true)
    void deleteRolesOf(@Param("userId") Long userId);

    @Modifying(flushAutomatically = true, clearAutomatically = true)
    @Query(value = "INSERT INTO user_roles (user_id, role_id, assigned_by) VALUES (:userId, :roleId, :assignedBy)",
            nativeQuery = true)
    void insertRole(@Param("userId") Long userId, @Param("roleId") Long roleId, @Param("assignedBy") Long assignedBy);
}
