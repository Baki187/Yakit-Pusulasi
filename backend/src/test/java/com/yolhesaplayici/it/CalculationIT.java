package com.yolhesaplayici.it;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

import java.math.BigDecimal;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.nullValue;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@ExtendWith(OutputCaptureExtension.class)
class CalculationIT extends AbstractIntegrationTest {

    private static final Map<String, Object> ORIGIN = Map.of("lat", 40.987654, "lon", 29.012345, "label", "Gizli Ev");
    private static final Map<String, Object> STOP = Map.of("lat", 40.73, "lon", 31.6);
    private static final Map<String, Object> DESTINATION = Map.of("lat", 39.923456, "lon", 32.856789);

    @Test
    @DisplayName("C1: misafir donanımla hesaplar; istatistikte user_id NULL satır")
    void c1GuestCalculatesWithTrim() throws Exception {
        long before = statsCount();
        JsonNode body = json(calculate(request(trimVehicle())).andExpect(status().isOk())
                .andExpect(jsonPath("$.legs.length()").value(1))
                .andExpect(jsonPath("$.legs[0].direction").value("OUTBOUND"))
                .andExpect(jsonPath("$.legs[0].geometry[0][0]").value(29.0)) // [boylam, enlem]
                .andExpect(jsonPath("$.totalDistanceKm").value(100.0))
                .andExpect(jsonPath("$.cityKm").value(20.0))
                .andExpect(jsonPath("$.highwayKm").value(80.0))
                .andExpect(jsonPath("$.durationMin").value(78.0))
                .andExpect(jsonPath("$.tolls.length()").value(0))
                .andExpect(jsonPath("$.tollCostTl").value(0.0))
                .andExpect(jsonPath("$.tollsIncluded").value(false))
                .andExpect(jsonPath("$.passengerCount").value(1))
                .andExpect(jsonPath("$.fuel.unit").value("L"))
                .andExpect(jsonPath("$.fuel.priceSource").value("national"))
                .andExpect(jsonPath("$.fuel.priceUpdatedAt").isNotEmpty())
                .andExpect(jsonPath("$.vehicle.userVehicleId", nullValue()))
                .andExpect(jsonPath("$.vehicle.trimId").value(anyTrimId("diesel"))));

        assertEquals(before + 1, statsCount());
        Map<String, Object> row = lastStats();
        assertNull(row.get("user_id"));
        assertEquals(anyTrimId("diesel"), row.get("trim_id"));
        assertEquals(new BigDecimal("100.00"), row.get("distance_km"));
        assertEquals(0, body.get("totalCostTl").decimalValue().compareTo((BigDecimal) row.get("total_cost_tl")));
        assertEquals(false, row.get("round_trip"));
        assertEquals(0, ((Number) row.get("stop_count")).intValue());
    }

    @Test
    @DisplayName("C2: kullanıcı yüzde +10 düzeltmeli kendi aracıyla hesaplar")
    void c2UserCalculatesWithOwnVehicle() throws Exception {
        TestUser user = register();
        // Clio 1.0 TCe Joy: fabrika 6.80 / 4.90
        Long trimId = jdbcTemplate.queryForObject(
                "SELECT id FROM trims WHERE trim_name = 'Clio 1.0 TCe Joy'", Long.class);
        long vehicleId = json(performAs(user, withJson(post("/api/me/vehicles"), Map.of("trimId", trimId,
                "activeFuelType", "petrol", "customFuelPrice", 50, "consumptionAdjustmentPercent", 10)))
                .andExpect(status().isCreated())).get("id").asLong();

        calculateAs(user, request(Map.of("userVehicleId", vehicleId))).andExpect(status().isOk())
                .andExpect(jsonPath("$.vehicle.userVehicleId").value(vehicleId))
                .andExpect(jsonPath("$.vehicle.consumptionCity").value(7.48))
                .andExpect(jsonPath("$.vehicle.consumptionHighway").value(5.39))
                .andExpect(jsonPath("$.vehicle.displayName").value("Renault Clio (2023)"))
                .andExpect(jsonPath("$.fuel.amount").value(5.81)) // 20 × 7,48/100 + 80 × 5,39/100 = 5,808
                .andExpect(jsonPath("$.fuel.priceSource").value("custom"))
                .andExpect(jsonPath("$.totalCostTl").value(290.4));
        assertEquals(user.id(), lastStats().get("user_id"));
    }

    @Test
    @DisplayName("C2: LPG katsayısı fabrika ve yüzde düzeltmeli tüketime uygulanır, doğrudan girilen değere uygulanmaz")
    void c2LpgFactorSkipsDirectConsumption() throws Exception {
        TestUser user = register();

        // 20 km şehir içi, 80 km otoyol; fabrika 6.80 / 4.90
        assertLpgAmount(user, Map.of(), 6.34);                                         // (1,36 + 3,92) × 1,2
        assertLpgAmount(user, Map.of("consumptionAdjustmentPercent", 10), 6.97);       // (1,496 + 4,312) × 1,2
        assertLpgAmount(user, Map.of("customConsumptionCityL100km", 10,
                "customConsumptionHighwayL100km", 8), 8.4);                            // 2 + 6,4
        assertLpgAmount(user, Map.of("customConsumptionCityL100km", 10), 6.7);         // 2 + 3,92 × 1,2
    }

    private void assertLpgAmount(TestUser user, Map<String, Object> consumption, double liters) throws Exception {
        Map<String, Object> vehicle = new HashMap<>(consumption);
        vehicle.put("trimId", jdbcTemplate.queryForObject(
                "SELECT id FROM trims WHERE trim_name = 'Clio 1.0 TCe Joy'", Long.class));
        vehicle.put("activeFuelType", "lpg");
        long vehicleId = json(performAs(user, withJson(post("/api/me/vehicles"), vehicle))
                .andExpect(status().isCreated())).get("id").asLong();
        calculateAs(user, request(Map.of("userVehicleId", vehicleId))).andExpect(status().isOk())
                .andExpect(jsonPath("$.fuel.amount").value(liters));
    }

    @Test
    @DisplayName("C3: başkasının aracı 404, misafir kayıtlı araçla 401")
    void c3SavedVehicleNeedsOwner() throws Exception {
        long vehicleId = addVehicle(register());

        calculateAs(register(), request(Map.of("userVehicleId", vehicleId))).andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"));
        calculate(request(Map.of("userVehicleId", vehicleId))).andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("UNAUTHORIZED"));
        assertTrue(EXTERNAL.requests().isEmpty());
    }

    @ParameterizedTest
    @ValueSource(strings = {"{\"userVehicleId\":1,\"trimId\":1}", "{}",
            "{\"userVehicleId\":1,\"customFuelPrice\":40}", "{\"trimId\":1}",
            "{\"trimId\":1,\"activeFuelType\":\"diesel\",\"customFuelPrice\":0}"})
    @DisplayName("C4: araç girdisi tam olarak bir biçimde değilse 400")
    void c4VehicleInputMustHaveOneForm(String vehicle) throws Exception {
        expectInvalid(calculate(request(objectMapper.readTree(vehicle))))
                .andExpect(jsonPath("$.fields[0]").value(vehicle.endsWith(":0}") ? "vehicle.customFuelPrice" : "vehicle"));
    }

    @Test
    @DisplayName("C4: donanımın yakıt türüyle uyuşmayan seçim 400, olmayan donanım 404")
    void c4IncompatibleFuelAndUnknownTrim() throws Exception {
        expectInvalid(calculate(request(Map.of("trimId", anyTrimId("diesel"), "activeFuelType", "petrol"))));
        calculate(request(Map.of("trimId", 999999, "activeFuelType", "diesel"))).andExpect(status().isNotFound());
    }

    @Test
    @DisplayName("C5: 9 ara durak, art arda aynı nokta ve geçersiz alanlar 400")
    void c5InvalidPointsAreRejected() throws Exception {
        Map<String, Object> body = request(trimVehicle());

        body.put("stops", Collections.nCopies(9, STOP));
        expectInvalid(calculate(body)).andExpect(jsonPath("$.fields[0]").value("stops"));
        body.put("stops", List.of(STOP, STOP));
        expectInvalid(calculate(body));
        body.put("stops", List.of(ORIGIN));
        expectInvalid(calculate(body));
        body.put("stops", List.of(Map.of("lat", 91, "lon", 29)));
        expectInvalid(calculate(body)).andExpect(jsonPath("$.fields[0]").value("stops[0].lat"));
        body.put("stops", Collections.singletonList(null));
        expectInvalid(calculate(body));

        body.put("stops", List.of());
        body.put("passengerCount", 10);
        expectInvalid(calculate(body)).andExpect(jsonPath("$.fields[0]").value("passengerCount"));
        body.remove("passengerCount");
        body.remove("destination");
        expectInvalid(calculate(body)).andExpect(jsonPath("$.fields[0]").value("destination"));
        assertTrue(EXTERNAL.requests().isEmpty());
    }

    @Test
    @DisplayName("C6: dönüş ayrı sorgulanır ve duraksızdır")
    void c6ReturnIsQueriedDirectly() throws Exception {
        Map<String, Object> body = request(trimVehicle());
        body.put("stops", List.of(STOP));
        body.put("roundTrip", true);

        calculate(body).andExpect(status().isOk())
                .andExpect(jsonPath("$.legs.length()").value(2))
                .andExpect(jsonPath("$.legs[1].direction").value("RETURN"))
                .andExpect(jsonPath("$.totalDistanceKm").value(200.0));

        List<String> requests = EXTERNAL.requests();
        assertEquals(2, requests.size());
        assertTrue(requests.get(0).startsWith(
                "/route/v1/driving/29.012345,40.987654;31.600000,40.730000;32.856789,39.923456?"), requests.get(0));
        assertTrue(requests.get(1).startsWith(
                "/route/v1/driving/32.856789,39.923456;29.012345,40.987654?"), requests.get(1));
        assertEquals(true, lastStats().get("round_trip"));
        assertEquals(1, ((Number) lastStats().get("stop_count")).intValue());
    }

    @Test
    @DisplayName("C7: rota yok 422, zaman aşımı ve sunucu hatası 503 (JSON); istatistik yazılmaz")
    void c7RoutingFailures() throws Exception {
        long before = statsCount();

        EXTERNAL.routeReplies(400, "{\"code\":\"NoRoute\",\"message\":\"Impossible route\"}", 0);
        expectError(422, "ROUTE_NOT_FOUND");
        EXTERNAL.routeReplies(200, FakeExternalServices.ROUTE, 2500);
        expectError(503, "ROUTING_UNAVAILABLE");
        EXTERNAL.routeReplies(502, "<html>", 0);
        expectError(503, "ROUTING_UNAVAILABLE");

        assertEquals(before, statsCount());
    }

    @Test
    @DisplayName("C9: misafirin 31. isteği 429 (sahte X-Forwarded-For ile de), girişli kullanıcınınki 200")
    void c9GuestRateLimit() throws Exception {
        String ip = uniqueIp();
        for (int i = 1; i <= 30; i++) {
            mockMvc.perform(get("/api/geocode/search").param("q", "Kadıköy").with(from(ip))
                    .header("X-Forwarded-For", "1.2.3." + i)).andExpect(status().isOk());
        }
        mockMvc.perform(get("/api/geocode/search").param("q", "Kadıköy").with(from(ip))
                        .header("X-Forwarded-For", "1.2.3.31"))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.error").value("TOO_MANY_REQUESTS"));
        // Sınır hesaplama ile ortak; katalog etkilenmez
        mockMvc.perform(withJson(post("/api/calculate/route-cost"), request(trimVehicle())).with(from(ip)))
                .andExpect(status().isTooManyRequests());
        mockMvc.perform(get("/api/vehicles/brands").with(from(ip))).andExpect(status().isOk());

        TestUser user = register();
        for (int i = 1; i <= 31; i++) {
            performAs(user, get("/api/geocode/search").param("q", "Kadıköy").with(from(ip)))
                    .andExpect(status().isOk());
        }
    }

    @Test
    @DisplayName("C10: kişi başı tutar toplamın üçte biri")
    void c10PerPersonCost() throws Exception {
        Map<String, Object> body = request(Map.of("trimId", anyTrimId("diesel"), "activeFuelType", "diesel",
                "customFuelPrice", 50));
        body.put("passengerCount", 3);

        JsonNode result = json(calculate(body).andExpect(status().isOk()));

        assertEquals(result.get("totalCostTl").asDouble() / 3, result.get("perPersonTl").asDouble(), 0.005);
        assertEquals(3, result.get("passengerCount").asInt());
    }

    @Test
    @DisplayName("C11: koordinat ve etiket istatistikte ve loglarda yok")
    void c11LocationIsNeitherStoredNorLogged(CapturedOutput output) throws Exception {
        calculate(request(trimVehicle())).andExpect(status().isOk());
        assertEquals(List.of("created_at", "distance_km", "fuel_cost_tl", "id", "round_trip", "stop_count",
                        "toll_cost_tl", "total_cost_tl", "trim_id", "user_id"),
                jdbcTemplate.queryForList("SELECT column_name FROM information_schema.columns "
                        + "WHERE table_name = 'route_calculations' ORDER BY column_name", String.class));

        EXTERNAL.routeReplies(500, "hata", 0);
        expectError(503, "ROUTING_UNAVAILABLE");
        EXTERNAL.routeReplies(200, FakeExternalServices.ROUTE, 2500);
        expectError(503, "ROUTING_UNAVAILABLE");

        assertTrue(output.getAll().contains("Rota servisi yanıt vermedi"), "Uyarı logu yakalanmadı");
        for (String secret : List.of("Gizli Ev", "40.987654", "29.012345", "39.923456", "32.856789")) {
            assertFalse(output.getAll().contains(secret), "Logda konum bilgisi var");
        }
    }

    private void expectError(int status, String code) throws Exception {
        calculate(request(trimVehicle())).andExpect(status().is(status))
                .andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_JSON))
                .andExpect(jsonPath("$.error").value(code))
                .andExpect(jsonPath("$.message").isNotEmpty())
                .andExpect(jsonPath("$.timestamp").isNotEmpty());
    }

    private static ResultActions expectInvalid(ResultActions result) throws Exception {
        return result.andExpect(status().isBadRequest()).andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
    }

    private Map<String, Object> trimVehicle() {
        return Map.of("trimId", anyTrimId("diesel"), "activeFuelType", "diesel");
    }

    private static Map<String, Object> request(Object vehicle) {
        return new HashMap<>(Map.of("origin", ORIGIN, "destination", DESTINATION, "vehicle", vehicle));
    }

    private ResultActions calculate(Object body) throws Exception {
        return mockMvc.perform(withJson(post("/api/calculate/route-cost"), body).with(from(uniqueIp())));
    }

    private ResultActions calculateAs(TestUser user, Object body) throws Exception {
        return performAs(user, withJson(post("/api/calculate/route-cost"), body));
    }

    private long statsCount() {
        return jdbcTemplate.queryForObject("SELECT COUNT(*) FROM route_calculations", Long.class);
    }

    private Map<String, Object> lastStats() {
        return jdbcTemplate.queryForMap("SELECT * FROM route_calculations ORDER BY id DESC LIMIT 1");
    }
}
