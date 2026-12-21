package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.Permission;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.Set;

@Repository
public interface PermissionRepository extends JpaRepository<Permission, Long> {

    /** Kullanıcının tüm rollerindeki yetki kodlarının birleşimi */
    @Query("SELECT DISTINCT p.code FROM User u JOIN u.roles r JOIN r.permissions p WHERE u.id = :userId")
    Set<String> findCodesByUserId(@Param("userId") Long userId);
}
