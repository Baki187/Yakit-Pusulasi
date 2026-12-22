package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.AppSetting;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface AppSettingRepository extends JpaRepository<AppSetting, String> {

    /** Satırları kilitler: aynı anda değiştiren iki yöneticiden ikincisi güncel değeri görür. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT s FROM AppSetting s ORDER BY s.settingKey")
    List<AppSetting> findAllForUpdate();
}
