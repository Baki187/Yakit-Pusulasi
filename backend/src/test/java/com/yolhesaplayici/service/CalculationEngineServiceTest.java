package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.OsrmRouteResponse;
import com.yolhesaplayici.dto.RouteCostRequest;
import com.yolhesaplayici.dto.RouteCostResponse;
import com.yolhesaplayici.entity.FuelPrice;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.repository.FuelPriceRepository;
import com.yolhesaplayici.repository.TrimRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class CalculationEngineServiceTest {

    private static final double DELTA = 0.001;
    private static final double PETROL = 42.0;   // ₺/L
    private static final double ELECTRIC = 5.5;  // ₺/kWh

    private TrimRepository trimRepository;
    private FuelPriceRepository fuelPriceRepository;
    private OsrmService osrmService;
    private FuelPriceService fuelPriceService;
    private CalculationEngineService service;

    @BeforeEach
    void setUp() {
        trimRepository = mock(TrimRepository.class);
        fuelPriceRepository = mock(FuelPriceRepository.class);
        osrmService = mock(OsrmService.class);
        fuelPriceService = mock(FuelPriceService.class);
        service = new CalculationEngineService(trimRepository, fuelPriceRepository, osrmService, fuelPriceService);

        when(fuelPriceRepository.findByFuelType("petrol")).thenReturn(Optional.of(price("petrol", PETROL)));
        when(fuelPriceRepository.findByFuelType("electric")).thenReturn(Optional.of(price("electric", ELECTRIC)));
        when(fuelPriceService.isStale(any())).thenReturn(false);
    }

    /** Rota: toplam km, yarısı şehir içi yarısı otoyol. */
    private void route(double km) {
        when(osrmService.getRoute(anyDouble(), anyDouble(), anyDouble(), anyDouble()))
                .thenReturn(OsrmRouteResponse.builder()
                        .totalDistanceKm(km).cityKm(km / 2).highwayKm(km / 2)
                        .segments(List.of()).routeGeometry(List.of())
                        .build());
    }

    @Test
    void benzinliArac_tekYakitTuruylaHesaplanir() {
        givenTrim(trim("petrol", 6.0, 4.0, null, null));
        route(200);

        RouteCostResponse r = service.calculateRouteCost(request("petrol", false));

        // 100 km × 6 L + 100 km × 4 L = 10 L → 420 ₺
        assertEquals(10.0, r.getOutbound().getEstimatedFuelL(), DELTA);
        assertEquals(420.0, r.getOutbound().getTotalCostTL(), DELTA);
        assertNull(r.getOutbound().getElectricKwh());
        assertNull(r.getPetrolPriceUsed());
    }

    @Test
    void phevElektrik_menzilIcinde_yalnizcaElektrikHarcar() {
        givenTrim(trim("phev", 6.5, 5.5, 60, 17.0));
        route(40);

        RouteCostResponse r = service.calculateRouteCost(request("electric", false));

        // 40 km × 17 kWh/100 = 6,8 kWh → 37,4 ₺, benzin yok
        assertEquals(6.8, r.getOutbound().getElectricKwh(), DELTA);
        assertEquals(0.0, r.getOutbound().getPetrolL(), DELTA);
        assertEquals(37.4, r.getOutbound().getTotalCostTL(), DELTA);
    }

    @Test
    void phevElektrik_menzilAsilinca_kalanKisimBenzinFiyatiylaHesaplanir() {
        givenTrim(trim("phev", 6.0, 6.0, 60, 17.0));
        route(460);

        RouteCostResponse r = service.calculateRouteCost(request("electric", false));

        // Elektrik: 60 km × 17/100 = 10,2 kWh → 56,1 ₺
        // Benzin:  400 km × 6/100  = 24 L     → 1008 ₺
        assertEquals(10.2, r.getOutbound().getElectricKwh(), DELTA);
        assertEquals(24.0, r.getOutbound().getPetrolL(), DELTA);
        assertEquals(56.1 + 1008.0, r.getOutbound().getTotalCostTL(), DELTA);
        assertEquals(PETROL, r.getPetrolPriceUsed(), DELTA);
        assertEquals(ELECTRIC, r.getFuelPriceUsed(), DELTA);
    }

    @Test
    void phevElektrik_gidisDonus_donusteKalanMenzilKullanilir() {
        givenTrim(trim("phev", 6.0, 6.0, 60, 17.0));
        route(40);

        RouteCostResponse r = service.calculateRouteCost(request("electric", true));

        // Gidiş 40 km tamamen elektrik; dönüşte 20 km elektrik + 20 km benzin
        assertEquals(0.0, r.getOutbound().getPetrolL(), DELTA);
        assertEquals(20 * 0.17, r.getReturnLeg().getElectricKwh(), DELTA);
        assertEquals(20 * 0.06, r.getReturnLeg().getPetrolL(), DELTA);
        assertEquals(60 * 0.17, r.getCombined().getElectricKwh(), DELTA);
        assertEquals(20 * 0.06, r.getCombined().getPetrolL(), DELTA);
    }

    @Test
    void phevElektrik_tuketimVerisiYoksa_hataVerir() {
        givenTrim(trim("phev", 6.0, 6.0, 60, null));
        route(100);

        ResponseStatusException ex = assertThrows(ResponseStatusException.class,
                () -> service.calculateRouteCost(request("electric", false)));
        assertEquals(422, ex.getStatusCode().value());
    }

    @Test
    void phevBenzinModu_eskisiGibiBenzinleHesaplanir() {
        givenTrim(trim("phev", 6.0, 6.0, 60, 17.0));
        route(100);

        RouteCostResponse r = service.calculateRouteCost(request("petrol", false));

        assertEquals(6.0, r.getOutbound().getEstimatedFuelL(), DELTA);
        assertEquals(6.0 * PETROL, r.getOutbound().getTotalCostTL(), DELTA);
        assertNull(r.getOutbound().getElectricKwh());
    }

    // --- yardımcılar ---

    private void givenTrim(Trim t) {
        when(trimRepository.findById(1L)).thenReturn(Optional.of(t));
    }

    private static Trim trim(String fuel, double city, double highway, Integer rangeKm, Double electricKwh) {
        Trim t = new Trim();
        t.setId(1L);
        t.setEngineFuelType(fuel);
        t.setConsumptionCityL100km(BigDecimal.valueOf(city));
        t.setConsumptionHighwayL100km(BigDecimal.valueOf(highway));
        t.setElectricRangeKm(rangeKm);
        t.setConsumptionElectricKwh100km(electricKwh != null ? BigDecimal.valueOf(electricKwh) : null);
        return t;
    }

    private static FuelPrice price(String type, double tl) {
        FuelPrice p = new FuelPrice();
        p.setFuelType(type);
        p.setPriceTl(BigDecimal.valueOf(tl));
        p.setUpdatedAt(LocalDateTime.now());
        return p;
    }

    private static RouteCostRequest request(String fuel, boolean roundTrip) {
        RouteCostRequest r = new RouteCostRequest();
        RouteCostRequest.Coordinate o = new RouteCostRequest.Coordinate();
        o.setLat(39.93); o.setLon(32.86);
        RouteCostRequest.Coordinate d = new RouteCostRequest.Coordinate();
        d.setLat(41.01); d.setLon(28.97);
        r.setOrigin(o);
        r.setDestination(d);
        r.setTrimId(1L);
        r.setActiveFuelType(fuel);
        r.setRoundTrip(roundTrip);
        return r;
    }
}
