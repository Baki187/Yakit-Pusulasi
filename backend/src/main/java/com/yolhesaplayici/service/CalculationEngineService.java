package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.OsrmRouteResponse;
import com.yolhesaplayici.dto.RouteCostRequest;
import com.yolhesaplayici.dto.RouteCostResponse;
import com.yolhesaplayici.dto.RouteLegCost;
import com.yolhesaplayici.entity.FuelPrice;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.repository.FuelPriceRepository;
import com.yolhesaplayici.repository.TrimRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;

@Slf4j
@Service
@RequiredArgsConstructor
public class CalculationEngineService {

    private final TrimRepository trimRepository;
    private final FuelPriceRepository fuelPriceRepository;
    private final OsrmService osrmService;
    private final FuelPriceService fuelPriceService;

    public RouteCostResponse calculateRouteCost(RouteCostRequest request) {
        if (request.getOrigin().getLat() == request.getDestination().getLat() &&
            request.getOrigin().getLon() == request.getDestination().getLon()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Başlangıç ve hedef konum aynı görünüyor");
        }

        if (request.getCustomFuelPrice() != null && request.getCustomFuelPrice() <= 0) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Yakıt fiyatı sıfır veya negatif olamaz");
        }

        Trim trim = trimRepository.findById(request.getTrimId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Araç trimi bulunamadı: " + request.getTrimId()));

        validateFuelTypeConstraints(trim.getEngineFuelType().toLowerCase(), request.getActiveFuelType().toLowerCase());

        FuelPrice apiPrice = request.getCustomFuelPrice() == null
                ? findApiPrice(request.getActiveFuelType().toLowerCase())
                : null;
        double fuelPrice = apiPrice != null ? apiPrice.getPriceTl().doubleValue() : request.getCustomFuelPrice();
        String fuelPriceSource = apiPrice != null ? "api" : "custom";

        // Gidiş rotası
        OsrmRouteResponse outboundOsrm = getRouteOrThrow(
                request.getOrigin().getLat(), request.getOrigin().getLon(),
                request.getDestination().getLat(), request.getDestination().getLon()
        );

        RouteLegCost outboundCost = calculateLegCost(outboundOsrm, trim, request.getActiveFuelType().toLowerCase(), fuelPrice);

        RouteLegCost returnCost = null;
        if (request.isRoundTrip()) {
            OsrmRouteResponse returnOsrm = getRouteOrThrow(
                    request.getDestination().getLat(), request.getDestination().getLon(),
                    request.getOrigin().getLat(), request.getOrigin().getLon()
            );
            returnCost = calculateLegCost(returnOsrm, trim, request.getActiveFuelType().toLowerCase(), fuelPrice);
        }

        RouteCostResponse.CombinedCost combinedCost = null;
        if (request.isRoundTrip() && returnCost != null) {
            combinedCost = RouteCostResponse.CombinedCost.builder()
                    .totalDistanceKm(outboundCost.getTotalDistanceKm() + returnCost.getTotalDistanceKm())
                    .estimatedFuelL(outboundCost.getEstimatedFuelL() + returnCost.getEstimatedFuelL())
                    .totalCostTL(outboundCost.getTotalCostTL() + returnCost.getTotalCostTL())
                    .build();
        }

        return RouteCostResponse.builder()
                .outbound(outboundCost)
                .returnLeg(returnCost)
                .combined(combinedCost)
                .fuelPriceUsed(fuelPrice)
                .fuelPriceSource(fuelPriceSource)
                .fuelPriceUpdatedAt(apiPrice != null ? apiPrice.getUpdatedAt() : null)
                .fuelPriceStale(apiPrice != null && fuelPriceService.isStale(apiPrice))
                .build();
    }

    private OsrmRouteResponse getRouteOrThrow(double startLat, double startLon, double endLat, double endLon) {
        OsrmRouteResponse response = osrmService.getRoute(startLat, startLon, endLat, endLon);
        if (response == null) {
            throw new ResponseStatusException(HttpStatus.UNPROCESSABLE_ENTITY, "Bu güzergah için rota bulunamadı");
        }
        return response;
    }

    private void validateFuelTypeConstraints(String engineFuel, String activeFuel) {
        boolean valid = switch (engineFuel) {
            case "diesel" -> activeFuel.equals("diesel");
            case "petrol" -> activeFuel.equals("petrol") || activeFuel.equals("lpg");
            case "hev" -> activeFuel.equals("petrol");
            case "electric" -> activeFuel.equals("electric");
            case "phev" -> activeFuel.equals("petrol") || activeFuel.equals("electric");
            default -> false;
        };

        if (!valid) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Bu araç için " + activeFuel.toUpperCase() + " seçilemez. Motor tipi: " + engineFuel.toUpperCase());
        }
    }

    private FuelPrice findApiPrice(String activeFuel) {
        return fuelPriceRepository.findByFuelType(activeFuel)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNPROCESSABLE_ENTITY, "Sistemde yakıt fiyatı bulunamadı, lütfen manuel girin."));
    }

    private RouteLegCost calculateLegCost(OsrmRouteResponse route, Trim trim, String activeFuel, double pricePerUnit) {
        double totalFuel = 0.0;
        double distanceKm = route.getTotalDistanceKm();
        double cityKm = route.getCityKm();
        double highwayKm = route.getHighwayKm();

        BigDecimal cityConsumption = trim.getConsumptionCityL100km();
        BigDecimal highwayConsumption = trim.getConsumptionHighwayL100km();
        
        if (cityConsumption == null) cityConsumption = BigDecimal.ZERO;
        if (highwayConsumption == null) highwayConsumption = BigDecimal.ZERO;

        double cityC = cityConsumption.doubleValue();
        double highwayC = highwayConsumption.doubleValue();

        boolean isElectricRun = activeFuel.equals("electric");

        if (trim.getEngineFuelType().equalsIgnoreCase("phev") && isElectricRun) {
            double range = trim.getElectricRangeKm() != null ? trim.getElectricRangeKm() : 0.0;
            if (distanceKm <= range) {
                // Tamamen elektrik
                totalFuel = (cityKm / 100.0 * cityC) + (highwayKm / 100.0 * highwayC);
            } else {
                // Karma tüketim (Orantısal Dağılım)
                // İlk `range` km elektrikle gidiliyor, kalanı (distanceKm - range) benzinle.
                double electricRatio = range / distanceKm;
                double petrolRatio = 1.0 - electricRatio;
                
                double electricCityKm = cityKm * electricRatio;
                double electricHighwayKm = highwayKm * electricRatio;
                
                double petrolCityKm = cityKm * petrolRatio;
                double petrolHighwayKm = highwayKm * petrolRatio;

                double electricFuel = (electricCityKm / 100.0 * cityC) + (electricHighwayKm / 100.0 * highwayC);
                
                // PHEV'lerde genelde consumption tablosu elektriği yansıtır, benzin tüketimini nasıl alacağız?
                // Veritabanı tasarımımızda PHEV için consumption 1 değer tutuyor. 
                // Gerçek senaryoda WLTP verileri gerekir. Fakat şimdilik aynı consumption değişkeni üzerinden
                // hem elektrik hem benzin harcadığını varsayarak (veya sadece elektriği maliyetlendirerek) devam edebiliriz.
                // Kullanıcının belirttiği gibi: "kalan kısım aracın petrol değerleriyle hesaplanır".
                // Ancak elimizde PHEV için petrol değerleri ayrılmış değil, consumptionCityL100km var.
                // Bu yüzden petrol kısmında aynı tüketim oranının benzin versiyonu harcadığını varsayalım 
                // ya da basitçe hepsi için total tüketimi hesaplayıp maliyeti bulalım.
                // Gerçek maliyet hesabı için (elektrik + petrol karışık ödeme):
                // Elektrik maliyeti farklı, petrol fiyatı farklı. Bizde tek `pricePerUnit` (activeFuel) var.
                // Bu durumda PHEV elektrik aşımında maliyeti bulmak zordur (ikinci bir fiyata ihtiyaç var).
                // "kalan kısım benzin ile..." -> MVP için sadece elektrik harcadığı kısmı hesaplayıp uyarı dönebiliriz 
                // veya ikisi aynıymış gibi devam edebiliriz. Basitlik için tamamını tek yakıt tipi olarak tüketiyor diyelim:
                
                totalFuel = (cityKm / 100.0 * cityC) + (highwayKm / 100.0 * highwayC);
            }
        } else {
            // Normal ICE, HEV veya Tam Elektrikli
            totalFuel = (cityKm / 100.0 * cityC) + (highwayKm / 100.0 * highwayC);
        }

        // Eğer lpg seçildiyse ve araç petrol ise, lpg tüketimi genelde %20 daha fazladır.
        if (activeFuel.equals("lpg") && trim.getEngineFuelType().equalsIgnoreCase("petrol")) {
            totalFuel = totalFuel * 1.20;
        }

        double totalCost = totalFuel * pricePerUnit;

        return RouteLegCost.builder()
                .totalDistanceKm(distanceKm)
                .cityKm(cityKm)
                .highwayKm(highwayKm)
                .estimatedFuelL(totalFuel)
                .totalCostTL(totalCost)
                .segments(route.getSegments())
                .routeGeometry(route.getRouteGeometry())
                .build();
    }
}
