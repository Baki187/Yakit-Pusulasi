package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.FuelUsageDto;
import com.yolhesaplayici.dto.GeoPointDto;
import com.yolhesaplayici.dto.RouteCostRequestDto;
import com.yolhesaplayici.dto.RouteCostResponseDto;
import com.yolhesaplayici.dto.RouteLegDto;
import com.yolhesaplayici.dto.RouteVehicleSummaryDto;
import com.yolhesaplayici.dto.TollItemDto;
import com.yolhesaplayici.dto.VehicleInputDto;
import com.yolhesaplayici.entity.FuelPrice;
import com.yolhesaplayici.entity.RouteCalculation;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.UserVehicle;
import com.yolhesaplayici.exception.FuelPriceMissingException;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.repository.FuelPriceRepository;
import com.yolhesaplayici.repository.TrimRepository;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.ConsumptionResolver.EffectiveConsumption;
import com.yolhesaplayici.service.FuelCostCalculator.FuelPlan;
import com.yolhesaplayici.service.FuelCostCalculator.LegFuel;
import com.yolhesaplayici.service.FuelCostCalculator.PhevElectric;
import com.yolhesaplayici.service.RoadSplitter.RoadSplit;
import com.yolhesaplayici.service.TollCalculator.LegTolls;
import lombok.RequiredArgsConstructor;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.authentication.AuthenticationCredentialsNotFoundException;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.List;
import java.util.function.Function;

/** Rota maliyeti hesaplamasını yürütür: doğrulama → araç → fiyat → rota → bacaklar → geçiş ücretleri → toplamlar → istatistik. */
@Service
@RequiredArgsConstructor
public class CalculationEngineService {

    static final int MAX_GEOMETRY_POINTS = 500;

    private static final int SCALE = 2;
    private static final double MIN_POINT_DISTANCE_METERS = 50;
    private static final String VEHICLE_OWN_MANAGE = "VEHICLE_OWN_MANAGE";
    private static final String ELECTRIC = "electric";
    private static final String PETROL = "petrol";
    private static final String PHEV = "phev";

    private final TrimRepository trimRepository;
    private final FuelPriceRepository fuelPriceRepository;
    private final FuelPriceService fuelPriceService;
    private final UserVehicleService userVehicleService;
    private final ConsumptionResolver consumptionResolver;
    private final FuelTypeValidator fuelTypeValidator;
    private final RoutingService routingService;
    private final RoadSplitter roadSplitter;
    private final FuelCostCalculator fuelCostCalculator;
    private final Co2Estimator co2Estimator;
    private final TollCalculator tollCalculator;
    private final CalculationStatsService calculationStatsService;
    private final AppSettingsService appSettingsService;

    /** Hesaplamaya giren araç; {@code userVehicleId} donanımla hesaplamada null. */
    private record TripVehicle(Long userVehicleId, String displayName, Trim trim, String activeFuelType,
                               BigDecimal customFuelPrice, EffectiveConsumption consumption) {

        boolean isPhevElectric() {
            return PHEV.equals(trim.getEngineFuelType()) && ELECTRIC.equals(activeFuelType);
        }
    }

    /** Kullanılan fiyatlar; {@code national} özel fiyatta, {@code petrol} PHEV elektrik modu dışında null. */
    private record TripPrices(BigDecimal unitPrice, FuelPrice national, FuelPrice petrol) {}

    /** @param user misafirde null */
    public RouteCostResponseDto calculateRouteCost(RouteCostRequestDto request, AuthenticatedUser user) {
        appSettingsService.requireStopLimit(request.stops().size());
        return calculate(request, user);
    }

    /** Kayıtlı rota, durak sınırı sonradan düşürülse de hesaplanabilir. */
    public RouteCostResponseDto calculateSavedRoute(RouteCostRequestDto request, AuthenticatedUser user) {
        return calculate(request, user);
    }

    private RouteCostResponseDto calculate(RouteCostRequestDto request, AuthenticatedUser user) {
        List<GeoPointDto> outboundPoints = outboundPoints(request);
        requireDistinctPoints(outboundPoints);

        TripVehicle vehicle = resolveVehicle(request.vehicle(), user);
        // Rota sorgusundan önce: eksik veri dış servis kotası harcamadan reddedilir
        requireConsumptionData(vehicle);
        TripPrices prices = resolvePrices(vehicle);

        List<RoutingResult> routes = new ArrayList<>();
        routes.add(routingService.route(outboundPoints));
        if (request.roundTrip()) {
            routes.add(routingService.route(List.of(request.destination(), request.origin()))); // duraksız
        }

        List<RoadSplit> splits = routes.stream().map(route -> roadSplitter.split(route.steps())).toList();
        List<LegFuel> fuels = fuelCostCalculator.calculate(toFuelPlan(vehicle, prices), splits);
        List<RouteLegDto> legs = new ArrayList<>();
        List<LegTolls> tolls = new ArrayList<>();
        for (int i = 0; i < routes.size(); i++) {
            String direction = i == 0 ? "OUTBOUND" : "RETURN";
            legs.add(toLeg(direction, routes.get(i), splits.get(i), fuels.get(i)));
            tolls.add(tollCalculator.calculate(direction, routes.get(i)));
        }

        RouteCostResponseDto response = toResponse(request, vehicle, prices, legs, tolls);
        calculationStatsService.record(toStats(request, response, user));
        return response;
    }

    // ---- noktalar ----

    private static List<GeoPointDto> outboundPoints(RouteCostRequestDto request) {
        List<GeoPointDto> points = new ArrayList<>();
        points.add(request.origin());
        points.addAll(request.stops());
        points.add(request.destination());
        return points;
    }

    private static void requireDistinctPoints(List<GeoPointDto> points) {
        for (int i = 1; i < points.size(); i++) {
            GeoPointDto a = points.get(i - 1);
            GeoPointDto b = points.get(i);
            if (GeoMath.distanceMeters(a.lat(), a.lon(), b.lat(), b.lon()) < MIN_POINT_DISTANCE_METERS) {
                throw new IllegalArgumentException("Art arda gelen iki nokta aynı olamaz");
            }
        }
    }

    // ---- araç ve fiyat ----

    private TripVehicle resolveVehicle(VehicleInputDto input, AuthenticatedUser user) {
        if (input.userVehicleId() == null) {
            Trim trim = trimRepository.findById(input.trimId())
                    .orElseThrow(() -> new ResourceNotFoundException("Donanım bulunamadı: " + input.trimId()));
            fuelTypeValidator.validate(trim.getEngineFuelType(), input.activeFuelType());
            return new TripVehicle(null, trim.catalogName(), trim, input.activeFuelType(), input.customFuelPrice(),
                    new EffectiveConsumption(trim.getConsumptionCityL100km(), trim.getConsumptionHighwayL100km()));
        }
        if (user == null) {
            throw new AuthenticationCredentialsNotFoundException("Kayıtlı araçla hesaplama giriş gerektirir");
        }
        if (!user.permissions().contains(VEHICLE_OWN_MANAGE)) {
            throw new AccessDeniedException("Kayıtlı araç yetkisi yok");
        }
        UserVehicle vehicle = userVehicleService.getVehicleOwnedBy(user.id(), input.userVehicleId());
        Trim trim = vehicle.getTrim();
        return new TripVehicle(vehicle.getId(), vehicle.displayName(), trim, vehicle.getActiveFuelType(),
                vehicle.getCustomFuelPrice(), consumptionResolver.resolve(trim, vehicle));
    }

    private TripPrices resolvePrices(TripVehicle vehicle) {
        FuelPrice national = vehicle.customFuelPrice() == null ? nationalPrice(vehicle.activeFuelType()) : null;
        FuelPrice petrol = vehicle.isPhevElectric() ? nationalPrice(PETROL) : null;
        return new TripPrices(national != null ? national.getPriceTl() : vehicle.customFuelPrice(), national, petrol);
    }

    private FuelPrice nationalPrice(String fuelType) {
        return fuelPriceRepository.findByFuelType(fuelType).orElseThrow(FuelPriceMissingException::new);
    }

    private static FuelPlan toFuelPlan(TripVehicle vehicle, TripPrices prices) {
        PhevElectric phev = null;
        if (vehicle.isPhevElectric()) {
            Integer range = vehicle.trim().getElectricRangeKm();
            phev = new PhevElectric(vehicle.trim().getConsumptionElectricKwh100km(),
                    BigDecimal.valueOf(range == null ? 0 : range), prices.petrol().getPriceTl());
        }
        return new FuelPlan(vehicle.activeFuelType(), vehicle.consumption(), prices.unitPrice(), phev);
    }

    private static void requireConsumptionData(TripVehicle vehicle) {
        if (vehicle.consumption().city() == null || vehicle.consumption().highway() == null) {
            throw new IllegalArgumentException("Bu araç için tüketim verisi yok");
        }
        BigDecimal electric = vehicle.trim().getConsumptionElectricKwh100km();
        if (vehicle.isPhevElectric() && (electric == null || electric.signum() <= 0)) {
            throw new IllegalArgumentException("Bu araç için elektrik tüketim verisi yok, benzin modunu seçin");
        }
    }

    // ---- yanıt ----

    private static RouteLegDto toLeg(String direction, RoutingResult route, RoadSplit split, LegFuel fuel) {
        return new RouteLegDto(direction,
                round(BigDecimal.valueOf(route.distanceMeters()).movePointLeft(3)),
                round(split.cityKm()),
                round(split.highwayKm()),
                BigDecimal.valueOf(route.durationSeconds()).divide(BigDecimal.valueOf(60), SCALE, RoundingMode.HALF_UP),
                fuel.amount(), fuel.costTl(), fuel.electricKwh(), fuel.petrolL(),
                simplify(route.geometry()));
    }

    /** Toplamlar yuvarlanmış bacak değerlerinden alınır; ekranda satırların toplamı genel toplamı verir. */
    private RouteCostResponseDto toResponse(RouteCostRequestDto request, TripVehicle vehicle, TripPrices prices,
                                            List<RouteLegDto> legs, List<LegTolls> legTolls) {
        boolean phevElectric = vehicle.isPhevElectric();
        BigDecimal amount = sum(legs, RouteLegDto::fuelAmount);
        BigDecimal petrolL = phevElectric ? sum(legs, RouteLegDto::petrolL) : null;
        BigDecimal fuelCost = sum(legs, RouteLegDto::fuelCostTl);
        List<TollItemDto> tolls = legTolls.stream().flatMap(leg -> leg.items().stream()).toList();
        BigDecimal tollCost = round(sum(tolls, TollItemDto::amountTl)); // geçiş yoksa 0.00
        BigDecimal totalCost = fuelCost.add(tollCost);
        boolean electric = ELECTRIC.equals(vehicle.activeFuelType());

        FuelUsageDto fuel = new FuelUsageDto(vehicle.activeFuelType(), amount, electric ? "kWh" : "L",
                phevElectric ? amount : null, petrolL,
                round(prices.unitPrice()),
                prices.national() != null ? "national" : "custom",
                prices.national() != null ? prices.national().getUpdatedAt() : null,
                isStale(prices.national()) || isStale(prices.petrol()),
                prices.petrol() != null ? round(prices.petrol().getPriceTl()) : null);

        return new RouteCostResponseDto(legs,
                sum(legs, RouteLegDto::distanceKm),
                sum(legs, RouteLegDto::cityKm),
                sum(legs, RouteLegDto::highwayKm),
                sum(legs, RouteLegDto::durationMin),
                fuel, fuelCost, tolls, tollCost, true, legTolls.stream().anyMatch(LegTolls::partial), totalCost,
                request.passengerCount(),
                totalCost.divide(BigDecimal.valueOf(request.passengerCount()), SCALE, RoundingMode.HALF_UP),
                phevElectric ? co2Estimator.estimateKg(PETROL, petrolL)
                        : co2Estimator.estimateKg(vehicle.activeFuelType(), amount),
                electric ? "TAILPIPE_ONLY" : null,
                new RouteVehicleSummaryDto(vehicle.userVehicleId(), vehicle.trim().getId(), vehicle.displayName(),
                        vehicle.trim().getEngineFuelType(), vehicle.activeFuelType(),
                        vehicle.consumption().city(), vehicle.consumption().highway()));
    }

    private boolean isStale(FuelPrice price) {
        return price != null && fuelPriceService.isStale(price);
    }

    private static RouteCalculation toStats(RouteCostRequestDto request, RouteCostResponseDto response,
                                            AuthenticatedUser user) {
        RouteCalculation calculation = new RouteCalculation();
        calculation.setUserId(user != null ? user.id() : null);
        calculation.setTrimId(response.vehicle().trimId());
        calculation.setDistanceKm(response.totalDistanceKm());
        calculation.setFuelCostTl(response.fuelCostTl());
        calculation.setTollCostTl(response.tollCostTl());
        calculation.setTotalCostTl(response.totalCostTl());
        calculation.setRoundTrip(request.roundTrip());
        calculation.setStopCount((short) request.stops().size());
        return calculation;
    }

    /** En çok {@link #MAX_GEOMETRY_POINTS} nokta: eşit aralıklı örnekleme, ilk ve son nokta korunur. */
    static List<double[]> simplify(List<double[]> geometry) {
        if (geometry.size() <= MAX_GEOMETRY_POINTS) {
            return geometry;
        }
        List<double[]> sampled = new ArrayList<>(MAX_GEOMETRY_POINTS);
        for (int i = 0; i < MAX_GEOMETRY_POINTS; i++) {
            sampled.add(geometry.get((int) ((long) i * (geometry.size() - 1) / (MAX_GEOMETRY_POINTS - 1))));
        }
        return sampled;
    }

    private static <T> BigDecimal sum(List<T> items, Function<T, BigDecimal> field) {
        return items.stream().map(field).reduce(BigDecimal.ZERO, BigDecimal::add);
    }

    private static BigDecimal round(BigDecimal value) {
        return value.setScale(SCALE, RoundingMode.HALF_UP);
    }
}
