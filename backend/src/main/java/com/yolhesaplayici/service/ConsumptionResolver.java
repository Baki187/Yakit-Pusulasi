package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.UserVehicle;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.math.RoundingMode;

/**
 * Aracın etkin tüketimini bulur: doğrudan değer → yüzde düzeltme → fabrika değeri.
 * Şehir içi ve otoyol ayrı hesaplanır. PHEV'in elektrik tüketimi düzeltmeden etkilenmez,
 * bu yüzden burada yer almaz; donanımdan okunur.
 */
@Component
public class ConsumptionResolver {

    private static final int SCALE = 2;
    private static final int MAX_INTEGER_DIGITS = 10;
    private static final BigDecimal HUNDRED = BigDecimal.valueOf(100);

    /**
     * L/100 km; elektrikli araçta kWh/100 km. Fabrika değeri de yoksa null.
     *
     * @param cityDirect    şehir içi değerini kullanıcı doğrudan girdi (aktif yakıtla ölçülmüş kabul edilir)
     * @param highwayDirect otoyol değerini kullanıcı doğrudan girdi
     */
    public record EffectiveConsumption(BigDecimal city, BigDecimal highway,
                                       boolean cityDirect, boolean highwayDirect) {

        /** Fabrika değeri veya yüzde düzeltmeli değer */
        public EffectiveConsumption(BigDecimal city, BigDecimal highway) {
            this(city, highway, false, false);
        }
    }

    public EffectiveConsumption resolve(Trim trim, UserVehicle vehicle) {
        BigDecimal percent = vehicle.getConsumptionAdjustmentPercent();
        return new EffectiveConsumption(
                resolve(trim.getConsumptionCityL100km(), vehicle.getCustomConsumptionCityL100km(), percent),
                resolve(trim.getConsumptionHighwayL100km(), vehicle.getCustomConsumptionHighwayL100km(), percent),
                vehicle.getCustomConsumptionCityL100km() != null,
                vehicle.getCustomConsumptionHighwayL100km() != null);
    }

    /**
     * Sütunların ölçeğine yuvarlar (NUMERIC(x,2)); null ise null.
     * İstekten gelen değere doğrulamadan önce uygulanır: 1e999999999 gibi bir sayı açılırsa bellek tükenirdi,
     * bu yüzden çok büyük değer yuvarlanmadan döner (üst sınır doğrulaması reddeder), çok küçük değer 0 sayılır.
     */
    public static BigDecimal round(BigDecimal value) {
        if (value == null) {
            return null;
        }
        long integerDigits = (long) value.precision() - value.scale();
        if (value.signum() == 0 || integerDigits < -SCALE) {
            return BigDecimal.ZERO.setScale(SCALE);
        }
        return integerDigits > MAX_INTEGER_DIGITS ? value : value.setScale(SCALE, RoundingMode.HALF_UP);
    }

    private static BigDecimal resolve(BigDecimal factory, BigDecimal custom, BigDecimal percent) {
        if (custom != null) {
            return custom;
        }
        if (percent == null || factory == null) {
            return factory;
        }
        return factory.multiply(HUNDRED.add(percent)).divide(HUNDRED, SCALE, RoundingMode.HALF_UP);
    }
}
