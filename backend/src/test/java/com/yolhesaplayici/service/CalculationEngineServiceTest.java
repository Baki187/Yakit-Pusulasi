package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.GeoPointDto;
import com.yolhesaplayici.dto.RouteCostRequestDto;
import com.yolhesaplayici.dto.RouteCostResponseDto;
import com.yolhesaplayici.dto.TollItemDto;
import com.yolhesaplayici.dto.VehicleInputDto;
import com.yolhesaplayici.entity.Brand;
import com.yolhesaplayici.entity.CarModel;
import com.yolhesaplayici.entity.FuelPrice;
import com.yolhesaplayici.entity.RouteCalculation;
import com.yolhesaplayici.entity.TollPoint;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.UserVehicle;
import com.yolhesaplayici.exception.FuelPriceMissingException;
import com.yolhesaplayici.exception.InvalidFieldException;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.repository.FuelPriceRepository;
import com.yolhesaplayici.repository.TrimRepository;
import com.yolhesaplayici.security.AuthenticatedUser;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.authentication.AuthenticationCredentialsNotFoundException;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.stream.IntStream;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.inOrder;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

class CalculationEngineServiceTest {

    private static final GeoPointDto ANKARA = new GeoPointDto(39.93, 32.86, "Ankara");
    private static final GeoPointDto BOLU = new GeoPointDto(40.73, 31.6, "Bolu");
    private static final GeoPointDto ISTANBUL = new GeoPointDto(41.01, 28.97, "İstanbul");
    private static final AuthenticatedUser USER = user(Set.of("CALC_RUN", "VEHICLE_OWN_MANAGE"));

    private final TrimRepository trimRepository = mock(TrimRepository.class);
    private final FuelPriceRepository fuelPriceRepository = mock(FuelPriceRepository.class);
    private final FuelPriceService fuelPriceService = mock(FuelPriceService.class);
    private final UserVehicleService userVehicleService = mock(UserVehicleService.class);
    private final RoutingService routingService = mock(RoutingService.class);
    private final TollTariffCache tollTariffCache = mock(TollTariffCache.class);
    private final AppSettingsService appSettingsService = mock(AppSettingsService.class);
    private final CalculationStatsService statsService = mock(CalculationStatsService.class);
    private final CalculationEngineService service = new CalculationEngineService(trimRepository, fuelPriceRepository,
            fuelPriceService, userVehicleService, new ConsumptionResolver(), new FuelTypeValidator(), routingService,
            new RoadSplitter(), new FuelCostCalculator(), new Co2Estimator(), new TollCalculator(tollTariffCache),
            statsService, appSettingsService);

    @BeforeEach
    void setUp() {
        when(tollTariffCache.get()).thenReturn(new TollTariffCache.Tariffs(List.of(), List.of()));
        givenPrice("petrol", "42.000");
        givenPrice("electric", "5.500");
        givenPrice("lpg", "18.500");
    }

    @Test
    void benzinliArac_tekYakitTuruylaHesaplanir() {
        givenTrim(trim("petrol", "6", "4", null, null));
        givenRoute(200);

        RouteCostResponseDto r = calculate("petrol", false, 1);

        // 100 km × 6 L + 100 km × 4 L = 10 L → 420 ₺
        assertEquals(1, r.legs().size());
        assertEquals("OUTBOUND", r.legs().get(0).direction());
        assertMoney("200.00", r.totalDistanceKm());
        assertMoney("100.00", r.cityKm());
        assertMoney("100.00", r.highwayKm());
        assertMoney("10.00", r.fuel().amount());
        assertEquals("L", r.fuel().unit());
        assertEquals("national", r.fuel().priceSource());
        assertMoney("42.00", r.fuel().priceUsed());
        assertMoney("420.00", r.fuelCostTl());
        assertMoney("420.00", r.totalCostTl());
        assertMoney("23.10", r.co2Kg());
        assertNull(r.co2Note());
        assertNull(r.fuel().electricKwh());
        assertNull(r.fuel().petrolPriceUsed());
        assertEquals("Marka Model (2023)", r.vehicle().displayName());
    }

    @Test
    void durakSiniriRotaServisindenOnceDenetlenir_kayitliRotadaDenetlenmez() {
        givenTrim(trim("petrol", "6", "4", null, null));
        givenRoute(200);
        doThrow(new InvalidFieldException("stops", "sınır")).when(appSettingsService).requireStopLimit(1);
        RouteCostRequestDto request = new RouteCostRequestDto(ANKARA, List.of(BOLU), ISTANBUL,
                new VehicleInputDto(null, 1L, "petrol", null), false, 1);

        assertThrows(InvalidFieldException.class, () -> service.calculateRouteCost(request, null));
        verifyNoInteractions(routingService);

        assertMoney("420.00", service.calculateSavedRoute(request, null).totalCostTl());
    }

    @Test
    void gecissizRotadaGecisUcretiSifirdir() {
        givenTrim(trim("petrol", "6", "4", null, null));
        givenRoute(200);

        RouteCostResponseDto r = calculate("petrol", false, 1);

        assertEquals(List.of(), r.tolls());
        assertMoney("0.00", r.tollCostTl());
        assertTrue(r.tollsIncluded());
        assertFalse(r.tollsPartial());
    }

    @Test
    void gecisUcretiHerYonIcinToplamaEklenir() {
        TollPoint bridge = new TollPoint();
        bridge.setName("Köprü");
        bridge.setType("bridge");
        bridge.setLatitude(new BigDecimal("0.5"));
        bridge.setLongitude(new BigDecimal("0.5"));
        bridge.setDetectionRadiusM(300);
        bridge.setPriceTl(new BigDecimal("59"));
        when(tollTariffCache.get()).thenReturn(new TollTariffCache.Tariffs(List.of(bridge), List.of()));
        givenTrim(trim("petrol", "6", "4", null, null));
        givenRoute(200); // geometri (0, 0) → (1, 1): köprü iki nokta arasında

        RouteCostResponseDto r = calculate("petrol", true, 4);

        assertEquals(List.of("OUTBOUND", "RETURN"), r.tolls().stream().map(TollItemDto::direction).toList());
        assertMoney("118.00", r.tollCostTl());
        assertMoney("840.00", r.fuelCostTl());
        assertMoney("958.00", r.totalCostTl());
        assertMoney("239.50", r.perPersonTl());
        RouteCalculation stats = recordedStats();
        assertMoney("118.00", stats.getTollCostTl());
        assertMoney("958.00", stats.getTotalCostTl());
    }

    @Test
    void adimGeometrisiYoksaGecisUcretleriEksikIsaretlenir() {
        givenTrim(trim("petrol", "6", "4", null, null));
        when(routingService.route(any())).thenReturn(new RoutingResult(1000, 60,
                List.of(new RoutingResult.Step(1000, 60, null, null, null)), points(2)));

        assertTrue(calculate("petrol", false, 1).tollsPartial());
    }

    @Test
    void phevElektrik_gidisDonus_menzilBirKezKullanilir() {
        givenTrim(trim("phev", "6", "6", 60, "17"));
        givenRoute(40);

        RouteCostResponseDto r = calculate("electric", true, 1);

        // Gidiş 40 km tamamen elektrik; dönüşte 20 km elektrik + 20 km benzin
        assertMoney("0.00", r.legs().get(0).petrolL());
        assertMoney("3.40", r.legs().get(1).electricKwh());
        assertMoney("1.20", r.legs().get(1).petrolL());
        assertMoney("10.20", r.fuel().amount());
        assertEquals("kWh", r.fuel().unit());
        assertMoney("10.20", r.fuel().electricKwh());
        assertMoney("1.20", r.fuel().petrolL());
        assertMoney("42.00", r.fuel().petrolPriceUsed());
        assertMoney("106.50", r.totalCostTl()); // 10,2 × 5,5 + 1,2 × 42
        assertMoney("2.77", r.co2Kg()); // yalnızca benzin: 1,2 × 2,31
        assertEquals("TAILPIPE_ONLY", r.co2Note());
    }

    @Test
    void phevElektrik_tuketimVerisiYoksa_rotaSorulmadanReddedilir() {
        givenTrim(trim("phev", "6", "6", 60, null));

        assertThrows(IllegalArgumentException.class, () -> calculate("electric", false, 1));
        verifyNoInteractions(routingService, statsService);
    }

    @Test
    void phevBenzinModu_benzinleHesaplanir() {
        givenTrim(trim("phev", "6", "6", 60, "17"));
        givenRoute(100);

        RouteCostResponseDto r = calculate("petrol", false, 1);

        assertMoney("6.00", r.fuel().amount());
        assertMoney("252.00", r.totalCostTl());
        assertNull(r.fuel().electricKwh());
        assertNull(r.co2Note());
    }

    @Test
    void donusAyriVeDuraksizSorgulanir() {
        givenTrim(trim("petrol", "6", "4", null, null));
        givenRoute(200);

        RouteCostResponseDto r = service.calculateRouteCost(new RouteCostRequestDto(
                ANKARA, List.of(BOLU), ISTANBUL, trimInput("petrol", null), true, 1), null);

        var order = inOrder(routingService);
        order.verify(routingService).route(List.of(ANKARA, BOLU, ISTANBUL));
        order.verify(routingService).route(List.of(ISTANBUL, ANKARA));
        assertEquals("RETURN", r.legs().get(1).direction());
        assertMoney("400.00", r.totalDistanceKm());
        assertMoney("840.00", r.totalCostTl());
    }

    @Test
    void kisiBasiMaliyetYuvarlanir() {
        givenTrim(trim("petrol", "6", "4", null, null));
        givenRoute(100); // 210 ₺

        assertMoney("70.00", calculate("petrol", false, 3).perPersonTl());
        assertMoney("52.50", calculate("petrol", false, 4).perPersonTl());
        assertMoney("23.33", calculate("petrol", false, 9).perPersonTl());
    }

    @Test
    void ozelFiyatUlusalFiyatinYerineGecer() {
        givenTrim(trim("petrol", "6", "4", null, null));
        givenRoute(200);

        RouteCostResponseDto r = service.calculateRouteCost(new RouteCostRequestDto(
                ANKARA, null, ISTANBUL, trimInput("petrol", "50"), null, null), null);

        assertEquals("custom", r.fuel().priceSource());
        assertNull(r.fuel().priceUpdatedAt());
        assertFalse(r.fuel().priceStale());
        assertMoney("500.00", r.totalCostTl());
    }

    @Test
    void eskiFiyatIsaretlenir() {
        givenTrim(trim("petrol", "6", "4", null, null));
        givenRoute(200);
        when(fuelPriceService.isStale(any())).thenReturn(true);

        assertTrue(calculate("petrol", false, 1).fuel().priceStale());
    }

    @Test
    void fiyatKaydiYoksaHataVerir() {
        givenTrim(trim("petrol", "6", "4", null, null));
        when(fuelPriceRepository.findByFuelType("petrol")).thenReturn(Optional.empty());

        assertThrows(FuelPriceMissingException.class, () -> calculate("petrol", false, 1));
        verifyNoInteractions(routingService);
    }

    @Test
    void kayitliAracEtkinTuketimiVeOzelFiyatiKullanilir() {
        givenRoute(200);
        UserVehicle vehicle = new UserVehicle();
        vehicle.setId(7L);
        vehicle.setNickname("Beyaz");
        vehicle.setTrim(trim("petrol", "6", "4", null, null));
        vehicle.setActiveFuelType("lpg");
        vehicle.setCustomFuelPrice(new BigDecimal("20.00"));
        vehicle.setConsumptionAdjustmentPercent(new BigDecimal("10"));
        when(userVehicleService.getVehicleOwnedBy(5L, 7L)).thenReturn(vehicle);

        RouteCostResponseDto r = service.calculateRouteCost(savedVehicleRequest(), USER);

        assertEquals(7L, r.vehicle().userVehicleId());
        assertEquals("Beyaz", r.vehicle().displayName());
        assertMoney("6.60", r.vehicle().consumptionCity());
        assertMoney("4.40", r.vehicle().consumptionHighway());
        assertMoney("13.20", r.fuel().amount()); // (6,6 + 4,4) × 1,2
        assertMoney("264.00", r.totalCostTl());
        assertEquals(5L, recordedStats().getUserId());
    }

    @Test
    void kayitliAracYetkiIster() {
        assertThrows(AuthenticationCredentialsNotFoundException.class,
                () -> service.calculateRouteCost(savedVehicleRequest(), null));
        assertThrows(AccessDeniedException.class,
                () -> service.calculateRouteCost(savedVehicleRequest(), user(Set.of("CALC_RUN"))));
        verifyNoInteractions(userVehicleService, routingService);
    }

    @Test
    void bilinmeyenDonanimVeUyumsuzYakitReddedilir() {
        when(trimRepository.findById(1L)).thenReturn(Optional.empty());
        assertThrows(ResourceNotFoundException.class, () -> calculate("petrol", false, 1));

        givenTrim(trim("diesel", "6", "4", null, null));
        assertThrows(IllegalArgumentException.class, () -> calculate("petrol", false, 1));
    }

    @Test
    void artArdaElliMetredenYakinNoktalarReddedilir() {
        GeoPointDto near = new GeoPointDto(ANKARA.lat() + 0.0004, ANKARA.lon(), null);  // ~44 m
        GeoPointDto apart = new GeoPointDto(ANKARA.lat() + 0.0005, ANKARA.lon(), null); // ~56 m
        givenTrim(trim("petrol", "6", "4", null, null));
        givenRoute(1);

        assertThrows(IllegalArgumentException.class, () -> calculateWithStops(ANKARA, near));
        assertThrows(IllegalArgumentException.class, () -> calculateWithStops(ANKARA, BOLU, BOLU));
        calculateWithStops(ANKARA, apart);
        calculateWithStops(ANKARA, BOLU, ANKARA, BOLU); // art arda olmayan tekrar serbest
    }

    @Test
    void istatistikKonumsuzKaydedilir() {
        givenTrim(trim("petrol", "6", "4", null, null));
        givenRoute(200);
        service.calculateRouteCost(new RouteCostRequestDto(
                ANKARA, List.of(BOLU), ISTANBUL, trimInput("petrol", null), true, 2), null);

        RouteCalculation stats = recordedStats();
        assertNull(stats.getUserId());
        assertEquals(1L, stats.getTrimId());
        assertMoney("400.00", stats.getDistanceKm());
        assertMoney("840.00", stats.getFuelCostTl());
        assertMoney("0.00", stats.getTollCostTl());
        assertMoney("840.00", stats.getTotalCostTl());
        assertTrue(stats.isRoundTrip());
        assertEquals(1, stats.getStopCount());
    }

    @Test
    void geometriEnCokBesYuzNoktayaIner() {
        List<double[]> small = points(500);
        assertSame(small, CalculationEngineService.simplify(small));

        for (int size : new int[]{501, 1234, 20_000}) {
            List<double[]> geometry = points(size);
            List<double[]> simplified = CalculationEngineService.simplify(geometry);
            assertEquals(500, simplified.size());
            assertArrayEquals(geometry.get(0), simplified.get(0));
            assertArrayEquals(geometry.get(size - 1), simplified.get(499));
            assertEquals(500, simplified.stream().map(point -> point[0]).distinct().count());
        }
    }

    // --- yardımcılar ---

    private RouteCostResponseDto calculate(String fuel, boolean roundTrip, int passengers) {
        return service.calculateRouteCost(new RouteCostRequestDto(
                ANKARA, List.of(), ISTANBUL, trimInput(fuel, null), roundTrip, passengers), null);
    }

    private void calculateWithStops(GeoPointDto origin, GeoPointDto... others) {
        List<GeoPointDto> points = List.of(others);
        service.calculateRouteCost(new RouteCostRequestDto(origin, points.subList(0, points.size() - 1),
                points.get(points.size() - 1), trimInput("petrol", null), false, 1), null);
    }

    private static RouteCostRequestDto savedVehicleRequest() {
        return new RouteCostRequestDto(ANKARA, null, ISTANBUL,
                new VehicleInputDto(7L, null, null, null), false, 1);
    }

    private static VehicleInputDto trimInput(String fuel, String customPrice) {
        return new VehicleInputDto(null, 1L, fuel, customPrice == null ? null : new BigDecimal(customPrice));
    }

    private RouteCalculation recordedStats() {
        ArgumentCaptor<RouteCalculation> captor = ArgumentCaptor.forClass(RouteCalculation.class);
        verify(statsService).record(captor.capture());
        return captor.getValue();
    }

    /** Yarısı şehir içi (36 km/sa), yarısı otoyol (100 km/sa) */
    private void givenRoute(double km) {
        double half = km * 500;
        List<RoutingResult.Step> steps =
                List.of(new RoutingResult.Step(half, half / 10, null, null, points(2)),
                        new RoutingResult.Step(half, half * 0.036, null, null, points(2)));
        when(routingService.route(any())).thenReturn(new RoutingResult(km * 1000, 3600, steps, points(2)));
    }

    private static List<double[]> points(int count) {
        return IntStream.range(0, count).mapToObj(i -> new double[]{i, i}).toList();
    }

    private void givenPrice(String type, String tl) {
        FuelPrice price = new FuelPrice();
        price.setFuelType(type);
        price.setPriceTl(new BigDecimal(tl));
        price.setUpdatedAt(LocalDateTime.now());
        when(fuelPriceRepository.findByFuelType(type)).thenReturn(Optional.of(price));
    }

    private void givenTrim(Trim trim) {
        when(trimRepository.findById(1L)).thenReturn(Optional.of(trim));
    }

    private static Trim trim(String fuel, String city, String highway, Integer rangeKm, String electricKwh) {
        Brand brand = new Brand();
        brand.setName("Marka");
        CarModel model = new CarModel();
        model.setName("Model");
        model.setBrand(brand);
        Trim t = new Trim();
        t.setId(1L);
        t.setModel(model);
        t.setYear(2023);
        t.setEngineFuelType(fuel);
        t.setConsumptionCityL100km(new BigDecimal(city));
        t.setConsumptionHighwayL100km(new BigDecimal(highway));
        t.setElectricRangeKm(rangeKm);
        t.setConsumptionElectricKwh100km(electricKwh != null ? new BigDecimal(electricKwh) : null);
        return t;
    }

    private static AuthenticatedUser user(Set<String> permissions) {
        return new AuthenticatedUser(5L, "kullanici@example.com", "Kullanıcı", "USER", permissions);
    }

    private static void assertMoney(String expected, BigDecimal actual) {
        assertEquals(new BigDecimal(expected), actual);
    }
}
