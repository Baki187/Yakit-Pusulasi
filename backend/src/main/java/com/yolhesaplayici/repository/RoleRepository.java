package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.Role;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface RoleRepository extends JpaRepository<Role, Long> {

    /** Yetkiler aynı sorguda yüklenir (misafir yetkileri oturum dışında okunur). */
    @EntityGraph(attributePaths = "permissions")
    Optional<Role> findByCode(String code);
}
