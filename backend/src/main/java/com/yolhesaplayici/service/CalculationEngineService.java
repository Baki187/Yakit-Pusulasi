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

        String engineFuel = trim.getEngineFuelType().toLowerCase();
        String activeFuel = request.getActiveFuelType().toLowerCase();
        validateFuelTypeConstraints(engineFuel, activeFuel);

        // Aktif yakıtın fiyatı (PHEV elektrik modunda: elektrik fiyatı)
        FuelPrice apiPrice = request.getCustomFuelPrice() == null ? findApiPrice(activeFuel) : null;
        double fuelPrice = apiPrice != null ? apiPrice.getPriceTl().doubleValue() : request.getCustomFuelPrice();
        String fuelPriceSource = apiPrice != null ? "api" : "custom";
        boolean stale = apiPrice != null && fuelPriceService.isStale(apiPrice);

        // PHEV elektrik modu: batarya bitince benzinle devam edilir, o kısım benzin fiyatıyla hesaplanır
        boolean phevElectric = engineFuel.equals("phev") && activeFuel.equals("electric");
        FuelPrice petrolPrice = null;
        double batteryKm = 0;
        if (phevElectric) {
            if (trim.getConsumptionElectricKwh100km() == null
                    || trim.getConsumptionElectricKwh100km().compareTo(BigDecimal.ZERO) <= 0) {
                throw new ResponseStatusException(HttpStatus.UNPROCESSABLE_ENTITY,
                        "Bu PHEV için elektrik tüketim verisi yok. Lütfen benzin modunu seçin.");
            }
            petrolPrice = findApiPrice("petrol");
            stale = stale || fuelPriceService.isStale(petrolPrice);
            batteryKm = trim.getElectricRangeKm() != null ? trim.getElectricRangeKm() : 0;
        }
        double petrolPricePerL = petrolPrice != null ? petrolPrice.getPriceTl().doubleValue() : 0;

        // Gidiş rotası
        OsrmRouteResponse outboundOsrm = getRouteOrThrow(
                request.getOrigin().getLat(), request.getOrigin().getLon(),
                request.getDestination().getLat(), request.getDestination().getLon()
        );
        RouteLegCost outboundCost = phevElectric
                ? calculatePhevElectricLegCost(outboundOsrm, trim, fuelPrice, petrolPricePerL, batteryKm)
                : calculateLegCost(outboundOsrm, trim, activeFuel, fuelPrice);

        RouteLegCost returnCost = null;
        if (request.isRoundTrip()) {
            OsrmRouteResponse returnOsrm = getRouteOrThrow(
                    request.getDestination().getLat(), request.getDestination().getLon(),
                    request.getOrigin().getLat(), request.getOrigin().getLon()
            );
            // Varışta şarj edilmediği varsayılır: dönüşte gidişten kalan menzil kullanılır
            double remainingBatteryKm = Math.max(0, batteryKm - outboundCost.getTotalDistanceKm());
            returnCost = phevElectric
                    ? calculatePhevElectricLegCost(returnOsrm, trim, fuelPrice, petrolPricePerL, remainingBatteryKm)
                    : calculateLegCost(returnOsrm, trim, activeFuel, fuelPrice);
        }

        RouteCostResponse.CombinedCost combinedCost = null;
        if (returnCost != null) {
            combinedCost = RouteCostResponse.CombinedCost.builder()
                    .totalDistanceKm(outboundCost.getTotalDistanceKm() + returnCost.getTotalDistanceKm())
                    .estimatedFuelL(outboundCost.getEstimatedFuelL() + returnCost.getEstimatedFuelL())
                    .electricKwh(sumNullable(outboundCost.getElectricKwh(), returnCost.getElectricKwh()))
                    .petrolL(sumNullable(outboundCost.getPetrolL(), returnCost.getPetrolL()))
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
                .fuelPriceStale(stale)
                .petrolPriceUsed(petrolPrice != null ? petrolPricePerL : null)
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

    private FuelPrice findApiPrice(String fuelType) {
        return fuelPriceRepository.findByFuelType(fuelType)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNPROCESSABLE_ENTITY, "Sistemde yakıt fiyatı bulunamadı, lütfen manuel girin."));
    }

    /** Benzin, dizel, LPG, HEV, tam elektrikli ve PHEV benzin modu: tek yakıt türü. */
    private RouteLegCost calculateLegCost(OsrmRouteResponse route, Trim trim, String activeFuel, double pricePerUnit) {
        double cityKm = route.getCityKm();
        double highwayKm = route.getHighwayKm();

        double totalFuel = (cityKm / 100.0 * cityConsumption(trim)) + (highwayKm / 100.0 * highwayConsumption(trim));

        // Benzinli araç LPG ile kullanılıyorsa tüketim genelde %20 daha fazladır
        if (activeFuel.equals("lpg") && trim.getEngineFuelType().equalsIgnoreCase("petrol")) {
            totalFuel = totalFuel * 1.20;
        }

        return RouteLegCost.builder()
                .totalDistanceKm(route.getTotalDistanceKm())
                .cityKm(cityKm)
                .highwayKm(highwayKm)
                .estimatedFuelL(totalFuel)
                .totalCostTL(totalFuel * pricePerUnit)
                .segments(route.getSegments())
                .routeGeometry(route.getRouteGeometry())
                .build();
    }

    /**
     * PHEV elektrik modu: ilk batteryKm elektrikle (kWh × elektrik fiyatı),
     * kalan kısım benzinle (L × benzin fiyatı) hesaplanır.
     * Şehir içi / otoyol oranı her iki kısımda da rotanın genel oranıyla aynı kabul edilir.
     */
    private RouteLegCost calculatePhevElectricLegCost(OsrmRouteResponse route, Trim trim,
                                                      double electricPricePerKwh, double petrolPricePerL,
                                                      double batteryKm) {
        double distanceKm = route.getTotalDistanceKm();
        double cityKm = route.getCityKm();
        double highwayKm = route.getHighwayKm();

        double electricKm = Math.min(distanceKm, Math.max(0, batteryKm));
        double electricRatio = distanceKm > 0 ? electricKm / distanceKm : 0;
        double petrolRatio = 1.0 - electricRatio;

        double electricKwh = electricKm / 100.0 * trim.getConsumptionElectricKwh100km().doubleValue();
        double petrolL = (cityKm * petrolRatio / 100.0 * cityConsumption(trim))
                + (highwayKm * petrolRatio / 100.0 * highwayConsumption(trim));

        double totalCost = electricKwh * electricPricePerKwh + petrolL * petrolPricePerL;

        return RouteLegCost.builder()
                .totalDistanceKm(distanceKm)
                .cityKm(cityKm)
                .highwayKm(highwayKm)
                .estimatedFuelL(petrolL)
                .electricKwh(electricKwh)
                .petrolL(petrolL)
                .totalCostTL(totalCost)
                .segments(route.getSegments())
                .routeGeometry(route.getRouteGeometry())
                .build();
    }

    private static double cityConsumption(Trim trim) {
        return trim.getConsumptionCityL100km() != null ? trim.getConsumptionCityL100km().doubleValue() : 0.0;
    }

    private static double highwayConsumption(Trim trim) {
        return trim.getConsumptionHighwayL100km() != null ? trim.getConsumptionHighwayL100km().doubleValue() : 0.0;
    }

    private static Double sumNullable(Double a, Double b) {
        if (a == null && b == null) return null;
        return (a != null ? a : 0) + (b != null ? b : 0);
    }
}
