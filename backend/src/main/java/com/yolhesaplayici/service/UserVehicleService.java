package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.UserVehicle;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.exception.VehicleLimitExceededException;
import com.yolhesaplayici.repository.TrimRepository;
import com.yolhesaplayici.repository.UserVehicleRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class UserVehicleService {

    private final UserVehicleRepository userVehicleRepository;
    private final TrimRepository trimRepository;
    private final FuelTypeValidator fuelTypeValidator;
    private final AppSettingsService appSettingsService;

    public List<UserVehicle> getVehicles(Long userId) {
        return userVehicleRepository.findByUserIdOrderByIsPrimaryDescCreatedAtAsc(userId);
    }

    /**
     * Araç kaydeder.
     * Kurallar:
     * 1. Kullanıcı başına en çok ayardaki sayıda araç (409 Conflict)
     * 2. active_fuel_type, engine_fuel_type ile uyumlu olmalı
     * 3. İlk araç otomatik is_primary = true
     * 4. Yüzde düzeltme ile doğrudan tüketim değeri birlikte gönderilemez
     */
    @Transactional
    public UserVehicle addVehicle(Long userId, UserVehicle vehicle) {
        // Araç sınırı kontrolü; sınır düşürülse de mevcut araçlar kalır
        long count = userVehicleRepository.countByUserId(userId);
        int limit = appSettingsService.get(AppSettingKey.MAX_VEHICLES);
        if (count >= limit) {
            throw new VehicleLimitExceededException(limit);
        }

        // Trim doğrulama
        Trim trim = trimRepository.findById(vehicle.getTrim().getId())
                .orElseThrow(() -> new ResourceNotFoundException("Trim bulunamadı"));

        // Yakıt türü kısıt kontrolü
        fuelTypeValidator.validate(trim.getEngineFuelType(), vehicle.getActiveFuelType());

        requireSingleConsumptionMode(vehicle);

        vehicle.setUserId(userId);
        vehicle.setTrim(trim);

        // İlk araçsa otomatik primary yap
        if (count == 0) {
            vehicle.setIsPrimary(true);
        } else {
            vehicle.setIsPrimary(false);
        }

        return userVehicleRepository.save(vehicle);
    }

    /**
     * Takma ad, aktif yakıt, özel fiyat ve kişisel tüketimi istekteki değerlerle değiştirir.
     * Null gelen isteğe bağlı alan temizlenir (ör. fabrika tüketimine dönüş). Donanım değişmez.
     */
    @Transactional
    public UserVehicle updateVehicle(Long userId, Long vehicleId, UserVehicle updates) {
        UserVehicle existing = getVehicleOwnedBy(userId, vehicleId);
        fuelTypeValidator.validate(existing.getTrim().getEngineFuelType(), updates.getActiveFuelType());
        requireSingleConsumptionMode(updates);

        existing.setNickname(updates.getNickname());
        existing.setActiveFuelType(updates.getActiveFuelType());
        existing.setCustomFuelPrice(updates.getCustomFuelPrice());
        existing.setConsumptionAdjustmentPercent(updates.getConsumptionAdjustmentPercent());
        existing.setCustomConsumptionCityL100km(updates.getCustomConsumptionCityL100km());
        existing.setCustomConsumptionHighwayL100km(updates.getCustomConsumptionHighwayL100km());

        return userVehicleRepository.save(existing);
    }

    /**
     * Belirtilen aracı birincil yapar.
     * Aynı userId'e ait tüm diğer araçların is_primary'si false yapılır.
     * Araç zaten birincilse hiçbir şey değişmez.
     */
    @Transactional
    public UserVehicle setPrimary(Long userId, Long vehicleId) {
        UserVehicle vehicle = getVehicleOwnedBy(userId, vehicleId);
        if (Boolean.TRUE.equals(vehicle.getIsPrimary())) {
            return vehicle;
        }
        userVehicleRepository.clearPrimaryForUser(userId);
        vehicle.setIsPrimary(true);
        return userVehicleRepository.save(vehicle);
    }

    /**
     * Aracı siler. Eğer primary araç siliniyorsa en eski araç yeni primary olur.
     */
    @Transactional
    public void deleteVehicle(Long userId, Long vehicleId) {
        UserVehicle vehicle = getVehicleOwnedBy(userId, vehicleId);
        boolean wasPrimary = Boolean.TRUE.equals(vehicle.getIsPrimary());
        userVehicleRepository.delete(vehicle);

        if (wasPrimary) {
            userVehicleRepository.findFirstByUserIdOrderByCreatedAtAsc(userId).ifPresent(oldest -> {
                oldest.setIsPrimary(true);
                userVehicleRepository.save(oldest);
            });
        }
    }

    private static void requireSingleConsumptionMode(UserVehicle vehicle) {
        boolean hasCustomValue = vehicle.getCustomConsumptionCityL100km() != null
                || vehicle.getCustomConsumptionHighwayL100km() != null;
        if (vehicle.getConsumptionAdjustmentPercent() != null && hasCustomValue) {
            throw new IllegalArgumentException("Yüzde düzeltme ile doğrudan tüketim değeri birlikte girilemez");
        }
    }

    /** Araç yoksa veya başkasınınsa aynı 404: aracın varlığı sızmaz. */
    public UserVehicle getVehicleOwnedBy(Long userId, Long vehicleId) {
        UserVehicle vehicle = userVehicleRepository.findById(vehicleId)
                .orElseThrow(() -> new ResourceNotFoundException("Araç bulunamadı: " + vehicleId));
        if (!vehicle.getUserId().equals(userId)) {
            throw new ResourceNotFoundException("Araç bulunamadı: " + vehicleId);
        }
        return vehicle;
    }
}
