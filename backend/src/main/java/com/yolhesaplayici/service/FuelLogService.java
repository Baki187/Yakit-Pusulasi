package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.ApplyRealConsumptionResponseDto;
import com.yolhesaplayici.dto.FuelLogRequestDto;
import com.yolhesaplayici.dto.FuelLogResponseDto;
import com.yolhesaplayici.dto.FuelStatsResponseDto;
import com.yolhesaplayici.dto.MonthlyFuelSummaryDto;
import com.yolhesaplayici.dto.PageResponseDto;
import com.yolhesaplayici.entity.FuelLog;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.UserVehicle;
import com.yolhesaplayici.exception.InvalidFieldException;
import com.yolhesaplayici.exception.RealConsumptionUnavailableException;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.mapper.FuelLogMapper;
import com.yolhesaplayici.mapper.UserVehicleMapper;
import com.yolhesaplayici.repository.FuelLogRepository;
import com.yolhesaplayici.service.ConsumptionResolver.EffectiveConsumption;
import com.yolhesaplayici.service.RealConsumptionCalculator.RealConsumption;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Clock;
import java.time.LocalDate;
import java.time.YearMonth;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.List;

/** Yakıt alım kayıtları, gerçek tüketim ve aylık harcama. */
@Service
@RequiredArgsConstructor
public class FuelLogService {

    private static final int SCALE = 2;
    private static final int MAX_PAGE_SIZE = 100;
    private static final int MAX_MONTHS = 24;
    private static final LocalDate MIN_DATE = LocalDate.of(2000, 1, 1);
    private static final LocalDate MAX_DATE = LocalDate.of(9999, 12, 31);
    /** Sunucu UTC'de çalışabilir; "bugün" ve "bu ay" kullanıcının takvimidir. */
    private static final ZoneId USER_ZONE = ZoneId.of("Europe/Istanbul");
    private static final Sort NEWEST_FIRST = Sort.by(Sort.Direction.DESC, "fueledAt", "id");

    private final FuelLogRepository fuelLogRepository;
    private final UserVehicleService userVehicleService;
    private final FuelTypeValidator fuelTypeValidator;
    private final ConsumptionResolver consumptionResolver;
    private final RealConsumptionCalculator realConsumptionCalculator;
    private final FuelLogMapper fuelLogMapper;
    private final UserVehicleMapper userVehicleMapper;
    private final Clock clock;

    @Transactional(readOnly = true)
    public PageResponseDto<FuelLogResponseDto> list(Long userId, Long vehicleId, LocalDate from, LocalDate to,
                                                    int page, int size) {
        if (page < 0) {
            throw new IllegalArgumentException("Sayfa numarası negatif olamaz");
        }
        if (size < 1 || size > MAX_PAGE_SIZE) {
            throw new IllegalArgumentException("Sayfa boyutu 1-" + MAX_PAGE_SIZE + " arasında olmalıdır");
        }
        LocalDate start = from == null ? MIN_DATE : from;
        LocalDate end = to == null ? MAX_DATE : to;
        Pageable pageable = PageRequest.of(page, size, NEWEST_FIRST);
        Page<FuelLog> logs;
        if (vehicleId == null) {
            logs = fuelLogRepository.findByUserIdAndFueledAtBetween(userId, start, end, pageable);
        } else {
            userVehicleService.getVehicleOwnedBy(userId, vehicleId);
            logs = fuelLogRepository.findByUserIdAndUserVehicleIdAndFueledAtBetween(
                    userId, vehicleId, start, end, pageable);
        }
        return PageResponseDto.of(logs.map(fuelLogMapper::toResponseDto));
    }

    @Transactional
    public FuelLogResponseDto create(Long userId, FuelLogRequestDto request) {
        // Yeni kayıt, aynı tarihteki kayıtların sonuncusudur
        validate(userId, request, Long.MAX_VALUE);
        FuelLog log = new FuelLog();
        log.setUserId(userId);
        fuelLogMapper.update(request, log);
        return fuelLogMapper.toResponseDto(fuelLogRepository.save(log));
    }

    @Transactional
    public FuelLogResponseDto update(Long userId, Long logId, FuelLogRequestDto request) {
        FuelLog log = findLog(userId, logId);
        validate(userId, request, logId);
        fuelLogMapper.update(request, log);
        return fuelLogMapper.toResponseDto(fuelLogRepository.save(log));
    }

    @Transactional
    public void delete(Long userId, Long logId) {
        fuelLogRepository.delete(findLog(userId, logId));
    }

    @Transactional(readOnly = true)
    public FuelStatsResponseDto stats(Long userId, Long vehicleId, int months) {
        if (months < 1 || months > MAX_MONTHS) {
            throw new IllegalArgumentException("Ay sayısı 1-" + MAX_MONTHS + " arasında olmalıdır");
        }
        UserVehicle vehicle = userVehicleService.getVehicleOwnedBy(userId, vehicleId);
        List<FuelLog> logs = fuelLogRepository.findByUserVehicleId(vehicleId);
        String activeFuelType = vehicle.getActiveFuelType();

        RealConsumption real = realConsumption(vehicle, logs);
        BigDecimal effective = effectiveCombined(vehicle);
        BigDecimal difference = realConsumptionCalculator.differencePercent(real.per100Km(), effective);
        return new FuelStatsResponseDto(vehicleId, activeFuelType, fuelLogMapper.unitOf(activeFuelType),
                real.per100Km(), real.intervalCount(), real.distanceKm(),
                effective == null ? null : effective.setScale(SCALE, RoundingMode.HALF_UP),
                difference, realConsumptionCalculator.shouldSuggest(difference),
                monthly(logs, activeFuelType, months));
    }

    /** Gerçek tüketimi yüzde düzeltme olarak araca yazar; doğrudan tüketim değerleri temizlenir. */
    @Transactional
    public ApplyRealConsumptionResponseDto applyRealConsumption(Long userId, Long vehicleId) {
        UserVehicle vehicle = userVehicleService.getVehicleOwnedBy(userId, vehicleId);
        BigDecimal real = realConsumption(vehicle, fuelLogRepository.findByUserVehicleId(vehicleId)).per100Km();
        if (real == null) {
            throw new RealConsumptionUnavailableException();
        }
        Trim trim = vehicle.getTrim();
        BigDecimal percent = realConsumptionCalculator.adjustmentPercent(real,
                new EffectiveConsumption(trim.getConsumptionCityL100km(), trim.getConsumptionHighwayL100km()),
                vehicle.getActiveFuelType());

        // Araç güncellemesi tam değiştirmedir: korunacak alanlar da gönderilir
        UserVehicle updates = new UserVehicle();
        updates.setNickname(vehicle.getNickname());
        updates.setActiveFuelType(vehicle.getActiveFuelType());
        updates.setCustomFuelPrice(vehicle.getCustomFuelPrice());
        updates.setConsumptionAdjustmentPercent(percent);
        UserVehicle updated = userVehicleService.updateVehicle(userId, vehicleId, updates);
        return new ApplyRealConsumptionResponseDto(
                userVehicleMapper.toResponseDto(updated, consumptionResolver.resolve(trim, updated)), percent);
    }

    // ---- doğrulama ----

    /** @param logId kaydın aynı tarihteki kayıtlar arasındaki yerini belirler */
    private void validate(Long userId, FuelLogRequestDto request, Long logId) {
        UserVehicle vehicle = userVehicleService.getVehicleOwnedBy(userId, request.userVehicleId());
        LocalDate date = request.fueledAt();
        if (date.isBefore(MIN_DATE) || date.isAfter(today())) {
            throw new InvalidFieldException("fueledAt", "Tarih 2000-01-01 ile bugün arasında olmalıdır");
        }
        if (!fuelTypeValidator.isValid(vehicle.getTrim().getEngineFuelType(), request.fuelType())) {
            throw new InvalidFieldException("fuelType", "Bu araç için bu yakıt türü seçilemez");
        }
        Integer before = fuelLogRepository.maxOdometerBefore(vehicle.getId(), date, logId);
        if (before != null && request.odometerKm() < before) {
            throw new InvalidFieldException("odometerKm", "Kilometre, önceki kayıttan (" + before + ") küçük olamaz");
        }
        Integer after = fuelLogRepository.minOdometerAfter(vehicle.getId(), date, logId);
        if (after != null && request.odometerKm() > after) {
            throw new InvalidFieldException("odometerKm", "Kilometre, sonraki kayıttan (" + after + ") büyük olamaz");
        }
    }

    // ---- istatistik ----

    /**
     * PHEV elektrik modunda gerçek tüketim hesaplanmaz: km sayacı benzinle gidilen yolu da içerir ve araçtaki
     * yüzde düzeltme elektrik tüketimine değil benzin tüketimine uygulanır.
     */
    private RealConsumption realConsumption(UserVehicle vehicle, List<FuelLog> logs) {
        return isPhevElectric(vehicle) ? new RealConsumption(null, 0, 0)
                : realConsumptionCalculator.calculate(logs, vehicle.getActiveFuelType());
    }

    private BigDecimal effectiveCombined(UserVehicle vehicle) {
        Trim trim = vehicle.getTrim();
        return isPhevElectric(vehicle) ? trim.getConsumptionElectricKwh100km()
                : realConsumptionCalculator.combined(
                        consumptionResolver.resolve(trim, vehicle), vehicle.getActiveFuelType());
    }

    private static boolean isPhevElectric(UserVehicle vehicle) {
        return "phev".equals(vehicle.getTrim().getEngineFuelType()) && "electric".equals(vehicle.getActiveFuelType());
    }

    /** İçinde bulunulan ay dahil son {@code months} ay; kaydı olmayan ay 0 değerlidir. */
    private List<MonthlyFuelSummaryDto> monthly(List<FuelLog> logs, String activeFuelType, int months) {
        YearMonth current = YearMonth.from(today());
        List<MonthlyFuelSummaryDto> result = new ArrayList<>(months);
        for (int i = months - 1; i >= 0; i--) {
            YearMonth month = current.minusMonths(i);
            BigDecimal cost = BigDecimal.ZERO.setScale(SCALE);
            BigDecimal amount = BigDecimal.ZERO.setScale(SCALE);
            int count = 0;
            for (FuelLog log : logs) {
                if (!YearMonth.from(log.getFueledAt()).equals(month)) {
                    continue;
                }
                cost = cost.add(log.getTotalCostTl());
                if (log.getFuelType().equals(activeFuelType)) {
                    amount = amount.add(log.getLiters());
                }
                count++;
            }
            result.add(new MonthlyFuelSummaryDto(month.toString(), cost, amount, count));
        }
        return result;
    }

    private LocalDate today() {
        return LocalDate.now(clock.withZone(USER_ZONE));
    }

    /** Kayıt yoksa veya başkasınınsa aynı 404: kaydın varlığı sızmaz. */
    private FuelLog findLog(Long userId, Long logId) {
        return fuelLogRepository.findByIdAndUserId(logId, userId)
                .orElseThrow(() -> new ResourceNotFoundException("Yakıt kaydı bulunamadı: " + logId));
    }
}
