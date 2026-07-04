package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.UserVehicle;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface UserVehicleRepository extends JpaRepository<UserVehicle, Long> {

    List<UserVehicle> findByUserIdOrderByIsPrimaryDescCreatedAtAsc(String userId);

    long countByUserId(String userId);

    Optional<UserVehicle> findByUserIdAndIsPrimaryTrue(String userId);

    /** Tüm araçların is_primary'sini false yap (primary değişimi öncesinde) */
    @Modifying
    @Query("UPDATE UserVehicle v SET v.isPrimary = false WHERE v.userId = :userId")
    void clearPrimaryForUser(@Param("userId") String userId);
}
