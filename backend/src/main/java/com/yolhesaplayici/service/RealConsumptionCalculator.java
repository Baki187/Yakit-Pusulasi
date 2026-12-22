package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.FuelLog;
import com.yolhesaplayici.service.ConsumptionResolver.EffectiveConsumption;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.Comparator;
import java.util.List;

/** Yakıt kayıtlarından gerçek tüketimi ve bunun araç tüketimiyle ilişkisini hesaplar. */
@Component
public class RealConsumptionCalculator {

    private static final int SCALE = 2;
    private static final int MIN_INTERVAL_KM = 50;
    private static final int MIN_TOTAL_KM = 100;
    private static final BigDecimal HUNDRED = BigDecimal.valueOf(100);
    private static final BigDecimal HALF = new BigDecimal("0.5");
    private static final BigDecimal SUGGEST_THRESHOLD_PERCENT = BigDecimal.valueOf(5);
    private static final BigDecimal MIN_ADJUSTMENT = BigDecimal.valueOf(-50);
    private static final BigDecimal MAX_ADJUSTMENT = HUNDRED;

    /** @param per100Km veri yetersizse null; aralık sayısı ve mesafe yine de doludur */
    public record RealConsumption(BigDecimal per100Km, int intervalCount, int distanceKm) {}

    /**
     * Ardışık iki "depo doldu" kaydı bir aralıktır; aralığın yakıtı, ilk kayıttan sonraki alımların toplamıdır.
     * Yalnızca aktif yakıt türündeki kayıtlar kullanılır.
     */
    public RealConsumption calculate(List<FuelLog> logs, String activeFuelType) {
        List<FuelLog> sorted = logs.stream()
                .filter(log -> log.getFuelType().equals(activeFuelType))
                .sorted(Comparator.comparing(FuelLog::getOdometerKm)
                        .thenComparing(FuelLog::getFueledAt)
                        .thenComparing(FuelLog::getId))
                .toList();

        FuelLog previousFull = null;
        BigDecimal intervalFuel = BigDecimal.ZERO;
        BigDecimal totalFuel = BigDecimal.ZERO;
        int totalKm = 0;
        int count = 0;
        for (FuelLog log : sorted) {
            intervalFuel = intervalFuel.add(log.getLiters());
            if (!log.getIsFullTank()) {
                continue;
            }
            int km = previousFull == null ? 0 : log.getOdometerKm() - previousFull.getOdometerKm();
            if (km >= MIN_INTERVAL_KM) {
                totalFuel = totalFuel.add(intervalFuel);
                totalKm += km;
                count++;
            }
            previousFull = log;
            intervalFuel = BigDecimal.ZERO;
        }
        BigDecimal per100Km = totalKm < MIN_TOTAL_KM ? null
                : totalFuel.multiply(HUNDRED).divide(BigDecimal.valueOf(totalKm), SCALE, RoundingMode.HALF_UP);
        return new RealConsumption(per100Km, count, totalKm);
    }

    /** Şehir içi ve otoyol ortalaması, aktif yakıtla (LPG katsayısı dahil); yuvarlanmaz. Veri yoksa null. */
    public BigDecimal combined(EffectiveConsumption consumption, String activeFuelType) {
        if (consumption.city() == null || consumption.highway() == null) {
            return null;
        }
        EffectiveConsumption actual = FuelCostCalculator.forActiveFuel(activeFuelType, consumption);
        return actual.city().add(actual.highway()).multiply(HALF);
    }

    /** {@code (gerçek / temel − 1) × 100}; temel tüketim yoksa null */
    public BigDecimal differencePercent(BigDecimal real, BigDecimal base) {
        if (real == null || base == null || base.signum() <= 0) {
            return null;
        }
        return real.subtract(base).multiply(HUNDRED).divide(base, SCALE, RoundingMode.HALF_UP);
    }

    public boolean shouldSuggest(BigDecimal differencePercent) {
        return differencePercent != null && differencePercent.abs().compareTo(SUGGEST_THRESHOLD_PERCENT) > 0;
    }

    /** Fabrika tüketimini gerçek değere getiren yüzde düzeltme (LPG katsayısı hesaba katılır). */
    public BigDecimal adjustmentPercent(BigDecimal real, EffectiveConsumption factory, String activeFuelType) {
        BigDecimal percent = differencePercent(real, combined(factory, activeFuelType));
        if (percent == null) {
            throw new IllegalArgumentException("Bu araç için tüketim verisi yok");
        }
        if (percent.compareTo(MIN_ADJUSTMENT) < 0 || percent.compareTo(MAX_ADJUSTMENT) > 0) {
            throw new IllegalArgumentException(
                    "Gerçek tüketim fabrika değerinden çok farklı; kayıtlarını kontrol et");
        }
        return percent;
    }
}
