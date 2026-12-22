package com.yolhesaplayici.repository;

import com.yolhesaplayici.entity.FuelPrice;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

@Repository
public interface FuelPriceRepository extends JpaRepository<FuelPrice, Long> {
    Optional<FuelPrice> findByFuelType(String fuelType);

    /**
     * Satırları kilitler: aynı anda iki güncelleme gelirse ikincisi eski fiyatı doğru okur.
     * Sabit sıra, iki isteğin birbirini kilitlemesini önler.
     */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT f FROM FuelPrice f WHERE f.fuelType IN :fuelTypes ORDER BY f.id")
    List<FuelPrice> findForUpdate(@Param("fuelTypes") Collection<String> fuelTypes);
}
