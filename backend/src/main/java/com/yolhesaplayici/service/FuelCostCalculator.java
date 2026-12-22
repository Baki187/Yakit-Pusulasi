package com.yolhesaplayici.service;

import com.yolhesaplayici.service.ConsumptionResolver.EffectiveConsumption;
import com.yolhesaplayici.service.RoadSplitter.RoadSplit;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.math.MathContext;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.List;

/** Bacakların yakıt miktarını ve maliyetini hesaplar. Sonuçlar 2 basamağa (HALF_UP) yuvarlanır. */
@Component
public class FuelCostCalculator {

    private static final int SCALE = 2;
    /** Benzinli araç LPG ile yaklaşık %20 fazla tüketir; doğrudan girilen değer zaten LPG tüketimidir. */
    private static final BigDecimal LPG_FACTOR = new BigDecimal("1.20");

    /**
     * Yolculukta kullanılan yakıt.
     *
     * @param consumption etkin tüketim (L/100 km; elektrikli araçta kWh/100 km; PHEV'de benzin)
     * @param unitPrice   aktif yakıtın birim fiyatı
     * @param phev        yalnızca PHEV elektrik modunda dolu
     */
    public record FuelPlan(String activeFuelType, EffectiveConsumption consumption, BigDecimal unitPrice,
                           PhevElectric phev) {}

    /** PHEV elektrik modu: menzil bitince benzinle devam edilir. */
    public record PhevElectric(BigDecimal kwhPer100Km, BigDecimal rangeKm, BigDecimal petrolPrice) {}

    /**
     * @param amount      aktif yakıtın miktarı (L; elektrikte kWh)
     * @param electricKwh yalnızca PHEV elektrik modunda dolu
     * @param petrolL     yalnızca PHEV elektrik modunda dolu
     */
    public record LegFuel(BigDecimal amount, BigDecimal costTl, BigDecimal electricKwh, BigDecimal petrolL) {}

    /** Bacaklar yolculuk sırasıyla verilir: PHEV menzili yolculuk boyunca bir kez kullanılır. */
    public List<LegFuel> calculate(FuelPlan plan, List<RoadSplit> legs) {
        List<LegFuel> result = new ArrayList<>();
        BigDecimal remainingRangeKm = plan.phev() != null ? plan.phev().rangeKm() : BigDecimal.ZERO;
        for (RoadSplit leg : legs) {
            if (plan.phev() == null) {
                result.add(singleFuel(plan, leg));
                continue;
            }
            BigDecimal electricKm = remainingRangeKm.min(leg.cityKm().add(leg.highwayKm()));
            result.add(phevElectric(plan, leg, electricKm));
            remainingRangeKm = remainingRangeKm.subtract(electricKm);
        }
        return result;
    }

    private static LegFuel singleFuel(FuelPlan plan, RoadSplit leg) {
        BigDecimal amount = roadFuel(forActiveFuel(plan.activeFuelType(), plan.consumption()), leg);
        return new LegFuel(round(amount), round(amount.multiply(plan.unitPrice())), null, null);
    }

    /** Aktif yakıtla gerçekleşen tüketim: LPG'de katsayı uygulanır, diğer yakıtlarda değişmez. */
    static EffectiveConsumption forActiveFuel(String activeFuelType, EffectiveConsumption consumption) {
        return "lpg".equals(activeFuelType) ? toLpg(consumption) : consumption;
    }

    /** Şehir içi ve otoyol ayrı değerlendirilir: yalnızca biri doğrudan girilmiş olabilir. */
    private static EffectiveConsumption toLpg(EffectiveConsumption consumption) {
        return new EffectiveConsumption(
                consumption.cityDirect() ? consumption.city() : consumption.city().multiply(LPG_FACTOR),
                consumption.highwayDirect() ? consumption.highway() : consumption.highway().multiply(LPG_FACTOR),
                consumption.cityDirect(), consumption.highwayDirect());
    }

    /** Şehir içi / otoyol oranı, elektrikle ve benzinle gidilen kısımda aynı kabul edilir. */
    private static LegFuel phevElectric(FuelPlan plan, RoadSplit leg, BigDecimal electricKm) {
        BigDecimal legKm = leg.cityKm().add(leg.highwayKm());
        BigDecimal kwh = per100Km(electricKm, plan.phev().kwhPer100Km());
        BigDecimal petrolL = legKm.signum() == 0 ? BigDecimal.ZERO
                : roadFuel(plan.consumption(), leg)
                        .multiply(legKm.subtract(electricKm))
                        .divide(legKm, MathContext.DECIMAL64);
        BigDecimal cost = kwh.multiply(plan.unitPrice()).add(petrolL.multiply(plan.phev().petrolPrice()));
        return new LegFuel(round(kwh), round(cost), round(kwh), round(petrolL));
    }

    private static BigDecimal roadFuel(EffectiveConsumption consumption, RoadSplit leg) {
        return per100Km(leg.cityKm(), consumption.city()).add(per100Km(leg.highwayKm(), consumption.highway()));
    }

    private static BigDecimal per100Km(BigDecimal km, BigDecimal consumption) {
        return km.multiply(consumption).movePointLeft(2);
    }

    private static BigDecimal round(BigDecimal value) {
        return value.setScale(SCALE, RoundingMode.HALF_UP);
    }
}
