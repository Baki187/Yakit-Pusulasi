package com.yolhesaplayici.it;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.test.web.servlet.ResultActions;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.nullValue;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@ExtendWith(OutputCaptureExtension.class)
class SavedRouteIT extends AbstractIntegrationTest {

    private static final Map<String, Object> ORIGIN = point("Gizli Ev", 40.987654, 29.012345);
    private static final Map<String, Object> DESTINATION = point("Ankara", 39.923456, 32.856789);
    private static final Map<String, Object> SAPANCA = point("Sapanca", 40.69, 30.27);
    private static final Map<String, Object> BOLU = point("Bolu", 40.73, 31.6);

    @Test
    @DisplayName("R1: kaydet, listele, aç; durak sırası korunur")
    void r1CreateListOpen() throws Exception {
        TestUser user = register();
        long vehicleId = addVehicle(user);
        Map<String, Object> body = route("  Okul yolu ");
        body.put("stops", List.of(BOLU, SAPANCA)); // alfabetik veya coğrafi değil, listedeki sıra
        body.put("userVehicleId", vehicleId);
        body.put("roundTrip", true);
        body.put("passengerCount", 3);
        body.put("daysPerWeek", 5);

        long id = json(create(user, body).andExpect(status().isCreated())
                .andExpect(jsonPath("$.name").value("Okul yolu"))).get("id").asLong();

        performAs(user, get("/api/me/routes/" + id)).andExpect(status().isOk())
                .andExpect(jsonPath("$.origin.label").value("Gizli Ev"))
                .andExpect(jsonPath("$.origin.lat").value(40.987654))
                .andExpect(jsonPath("$.origin.lon").value(29.012345))
                .andExpect(jsonPath("$.destination.lon").value(32.856789))
                .andExpect(jsonPath("$.stops[*].label", contains("Bolu", "Sapanca")))
                .andExpect(jsonPath("$.stops[0].lat").value(40.73))
                .andExpect(jsonPath("$.stops[0].lon").value(31.6))
                .andExpect(jsonPath("$.userVehicleId").value(vehicleId))
                .andExpect(jsonPath("$.vehicle.userVehicleId").value(vehicleId))
                .andExpect(jsonPath("$.vehicle.displayName").value("Araç"))
                .andExpect(jsonPath("$.roundTrip").value(true))
                .andExpect(jsonPath("$.passengerCount").value(3))
                .andExpect(jsonPath("$.daysPerWeek").value(5))
                .andExpect(jsonPath("$.lastUsedAt").isNotEmpty())
                .andExpect(jsonPath("$.expiresAt", nullValue())); // saklama süresi varsayılanı sınırsız
        assertEquals(List.of(1, 2), jdbcTemplate.queryForList(
                "SELECT position FROM saved_route_stops WHERE saved_route_id = ? ORDER BY id", Integer.class, id));

        performAs(user, get("/api/me/routes")).andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].id").value(id))
                .andExpect(jsonPath("$[0].originLabel").value("Gizli Ev"))
                .andExpect(jsonPath("$[0].destinationLabel").value("Ankara"))
                .andExpect(jsonPath("$[0].stopCount").value(2))
                .andExpect(jsonPath("$[0].vehicleName").value("Araç"));
    }

    @Test
    @DisplayName("R1: isteğe bağlı alanlar gönderilmezse varsayılanlar; araçsız rota kaydedilir")
    void r1OptionalFieldsHaveDefaults() throws Exception {
        create(register(), route("Sade")).andExpect(status().isCreated())
                .andExpect(jsonPath("$.stops.length()").value(0))
                .andExpect(jsonPath("$.vehicle", nullValue()))
                .andExpect(jsonPath("$.roundTrip").value(false))
                .andExpect(jsonPath("$.passengerCount").value(1))
                .andExpect(jsonPath("$.daysPerWeek", nullValue()));
    }

    @Test
    @DisplayName("R1: liste son kullanıma göre azalan; arama harf duyarsız, % joker değil; süre expiresAt'e yansır")
    void r1ListOrderSearchAndExpiry() throws Exception {
        TestUser user = register();
        long school = createRoute(user, "Okul");
        long work = createRoute(user, "Ofis %50");
        setLastUsed(school, LocalDateTime.of(2026, 1, 31, 10, 0));
        setLastUsed(work, LocalDateTime.of(2026, 1, 30, 10, 0));
        performAs(user, withJson(put("/api/me/settings"), Map.of("routeRetention", "1m"))).andExpect(status().isOk());

        performAs(user, get("/api/me/routes")).andExpect(status().isOk())
                .andExpect(jsonPath("$[*].name", contains("Okul", "Ofis %50")))
                .andExpect(jsonPath("$[0].expiresAt").value("2026-02-28T10:00:00"));
        performAs(user, get("/api/me/routes").param("q", "OKU"))
                .andExpect(jsonPath("$[*].name", contains("Okul")));
        performAs(user, get("/api/me/routes").param("q", "%"))
                .andExpect(jsonPath("$[*].name", contains("Ofis %50")));
        performAs(user, get("/api/me/routes").param("q", "yok")).andExpect(jsonPath("$.length()").value(0));
    }

    @Test
    @DisplayName("R1: güncelleme tam değiştirmedir; duraklar baştan yazılır, son kullanım yenilenir")
    void r1UpdateReplacesEverything() throws Exception {
        TestUser user = register();
        Map<String, Object> body = route("Rota");
        body.put("stops", List.of(BOLU, SAPANCA));
        body.put("userVehicleId", addVehicle(user));
        body.put("daysPerWeek", 5);
        long id = json(create(user, body).andExpect(status().isCreated())).get("id").asLong();
        setLastUsed(id, LocalDateTime.of(2026, 1, 1, 0, 0));

        Map<String, Object> replacement = route("ROTA"); // kendi adının harf farkı çakışma sayılmaz
        replacement.put("stops", List.of(SAPANCA, BOLU, SAPANCA));
        performAs(user, withJson(put("/api/me/routes/" + id), replacement)).andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("ROTA"))
                .andExpect(jsonPath("$.stops[*].label", contains("Sapanca", "Bolu", "Sapanca")))
                .andExpect(jsonPath("$.vehicle", nullValue()))
                .andExpect(jsonPath("$.daysPerWeek", nullValue()));

        assertEquals(3, countRows("saved_route_stops", "saved_route_id", id));
        assertRecentlyUsed(id);
    }

    @Test
    @DisplayName("R2: aynı ad (farklı harf) 409; başka kullanıcıda serbest")
    void r2DuplicateName() throws Exception {
        TestUser user = register();
        createRoute(user, "Okul yolu");
        long other = createRoute(user, "Ofis");

        create(user, route(" OKUL YOLU")).andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("ROUTE_NAME_EXISTS"));
        performAs(user, withJson(put("/api/me/routes/" + other), route("okul YOLU"))).andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("ROUTE_NAME_EXISTS"));
        create(register(), route("Okul yolu")).andExpect(status().isCreated());
    }

    @Test
    @DisplayName("R2: 51. rota 409")
    void r2RouteLimit() throws Exception {
        TestUser user = register();
        jdbcTemplate.update("""
                INSERT INTO saved_routes (user_id, name, origin_label, origin_lat, origin_lng,
                                          destination_label, destination_lat, destination_lng)
                SELECT ?, 'Rota ' || n, 'A', 41, 29, 'B', 40, 32 FROM generate_series(1, 49) n""", user.id());

        create(user, route("Ellinci")).andExpect(status().isCreated());
        create(user, route("Fazla")).andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("ROUTE_LIMIT_REACHED"));
    }

    @Test
    @DisplayName("R3: 9 durak ve diğer geçersiz alanlar 400; başkasının aracı 404")
    void r3InvalidInput() throws Exception {
        TestUser user = register();

        expectInvalid(user, "stops", Collections.nCopies(9, BOLU), "stops");
        expectInvalid(user, "stops", List.of(Map.of("lat", 40, "lon", 30)), "stops[0].label");
        expectInvalid(user, "stops", List.of(point(" ", 40, 30)), "stops[0].label");
        expectInvalid(user, "origin", Map.of("lat", 40, "lon", 30), "origin.label");
        expectInvalid(user, "origin", point("a".repeat(201), 40, 30), "origin.label");
        expectInvalid(user, "destination", point("A", 91, 30), "destination.lat");
        expectInvalid(user, "destination", null, "destination");
        expectInvalid(user, "name", "  ", "name");
        expectInvalid(user, "name", "a".repeat(101), "name");
        expectInvalid(user, "daysPerWeek", 8, "daysPerWeek");
        expectInvalid(user, "daysPerWeek", 0, "daysPerWeek");
        expectInvalid(user, "passengerCount", 10, "passengerCount");

        Map<String, Object> body = route("Rota");
        body.put("stops", Collections.nCopies(8, BOLU));
        create(user, body).andExpect(status().isCreated());

        body = route("Başkasının aracı");
        body.put("userVehicleId", addVehicle(register()));
        create(user, body).andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"));
        assertEquals(1, countRows("saved_routes", "user_id", user.id()));
    }

    @Test
    @DisplayName("R4 / T13: başkasının rotası okunamaz, değiştirilemez, silinemez, hesaplanamaz (404); misafir 401")
    void r4OthersRouteIsNotFound() throws Exception {
        TestUser owner = register();
        TestUser other = register();
        long id = createRoute(owner, "Rota");
        String path = "/api/me/routes/" + id;
        Map<String, Object> vehicle = Map.of("userVehicleId", addVehicle(other));

        performAs(other, get(path)).andExpect(status().isNotFound());
        performAs(other, withJson(put(path), route("Ele geçirildi"))).andExpect(status().isNotFound());
        performAs(other, delete(path)).andExpect(status().isNotFound());
        performAs(other, withJson(post(path + "/calculate"), vehicle)).andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"));
        performAs(other, get("/api/me/routes")).andExpect(jsonPath("$.length()").value(0));
        mockMvc.perform(get(path)).andExpect(status().isUnauthorized());
        assertTrue(EXTERNAL.requests().isEmpty());

        performAs(owner, get(path)).andExpect(status().isOk()).andExpect(jsonPath("$.name").value("Rota"));
        performAs(owner, delete(path)).andExpect(status().isNoContent());
        performAs(owner, get(path)).andExpect(status().isNotFound());
    }

    @Test
    @DisplayName("R5: yeniden hesaplama ve aylık maliyet; son kullanım güncellenir, istatistik yazılır")
    void r5Recalculate() throws Exception {
        TestUser user = register();
        Map<String, Object> body = route("Okul");
        body.put("stops", List.of(BOLU));
        body.put("userVehicleId", addVehicle(user));
        body.put("roundTrip", true);
        body.put("passengerCount", 2);
        body.put("daysPerWeek", 5);
        long id = json(create(user, body).andExpect(status().isCreated())).get("id").asLong();
        setLastUsed(id, LocalDateTime.of(2026, 1, 1, 0, 0));

        JsonNode response = json(performAs(user, post("/api/me/routes/" + id + "/calculate")) // gövdesiz
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.result.legs.length()").value(2))
                .andExpect(jsonPath("$.result.passengerCount").value(2)));

        BigDecimal total = response.at("/result/totalCostTl").decimalValue();
        assertTrue(total.signum() > 0);
        assertEquals(0, total.multiply(BigDecimal.valueOf(5 * 52))
                .divide(BigDecimal.valueOf(12), 2, RoundingMode.HALF_UP)
                .compareTo(response.get("monthlyCostTl").decimalValue()));
        assertTrue(EXTERNAL.requests().get(0).startsWith(
                "/route/v1/driving/29.012345,40.987654;31.600000,40.730000;32.856789,39.923456?"));
        assertRecentlyUsed(id);
        assertEquals(1, countRows("route_calculations", "user_id", user.id()));
    }

    @Test
    @DisplayName("R5: gün sayısı yoksa aylık maliyet null; rota servisi hatası aynen döner ve son kullanım değişmez")
    void r5NoDaysAndRoutingFailure() throws Exception {
        TestUser user = register();
        Map<String, Object> body = route("Okul");
        body.put("userVehicleId", addVehicle(user));
        long id = json(create(user, body).andExpect(status().isCreated())).get("id").asLong();
        performAs(user, withJson(post("/api/me/routes/" + id + "/calculate"), Map.of())).andExpect(status().isOk())
                .andExpect(jsonPath("$.monthlyCostTl", nullValue()));

        LocalDateTime before = LocalDateTime.of(2026, 1, 1, 0, 0);
        setLastUsed(id, before);
        EXTERNAL.routeReplies(502, "<html>", 0);
        performAs(user, post("/api/me/routes/" + id + "/calculate")).andExpect(status().isServiceUnavailable())
                .andExpect(jsonPath("$.error").value("ROUTING_UNAVAILABLE"));
        assertEquals(before, lastUsed(id));
    }

    @Test
    @DisplayName("R6: araç silinince rota kalır; araçsız hesaplama 409, araçla 200, başkasının aracıyla 404")
    void r6VehicleDeleted() throws Exception {
        TestUser user = register();
        long vehicleId = addVehicle(user);
        Map<String, Object> body = route("Okul");
        body.put("userVehicleId", vehicleId);
        long id = json(create(user, body).andExpect(status().isCreated())).get("id").asLong();
        performAs(user, delete("/api/me/vehicles/" + vehicleId)).andExpect(status().isNoContent());
        String path = "/api/me/routes/" + id;

        performAs(user, get(path)).andExpect(status().isOk())
                .andExpect(jsonPath("$.vehicle", nullValue()))
                .andExpect(jsonPath("$.userVehicleId", nullValue()));
        performAs(user, post(path + "/calculate")).andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("ROUTE_VEHICLE_MISSING"));

        long newVehicle = addVehicle(user);
        performAs(user, withJson(post(path + "/calculate"), Map.of("userVehicleId", newVehicle)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.result.vehicle.userVehicleId").value(newVehicle));
        performAs(user, withJson(post(path + "/calculate"), Map.of("userVehicleId", addVehicle(register()))))
                .andExpect(status().isNotFound());
    }

    @Test
    @DisplayName("R9: hesap silinince rotalar, durakları ve yakıt kayıtları kalmaz")
    void r9AccountDeletion() throws Exception {
        TestUser user = register();
        TestUser other = register();
        Map<String, Object> body = route("Okul");
        body.put("stops", List.of(BOLU));
        long id = json(create(user, body).andExpect(status().isCreated())).get("id").asLong();
        createRoute(other, "Okul");
        jdbcTemplate.update("""
                INSERT INTO fuel_logs (user_id, user_vehicle_id, fueled_at, fuel_type, liters, total_cost_tl, odometer_km)
                VALUES (?, ?, CURRENT_DATE, 'diesel', 40, 1600, 1000)""", user.id(), addVehicle(user));

        performAs(user, withJson(delete("/api/me"), Map.of("password", PASSWORD))).andExpect(status().isNoContent());

        assertEquals(0, countRows("saved_routes", "user_id", user.id()));
        assertEquals(0, countRows("saved_route_stops", "saved_route_id", id));
        assertEquals(0, countRows("fuel_logs", "user_id", user.id()));
        assertEquals(1, countRows("saved_routes", "user_id", other.id()));
    }

    @Test
    @DisplayName("Konum ve etiket loglanmaz")
    void locationIsNotLogged(CapturedOutput output) throws Exception {
        TestUser user = register();
        Map<String, Object> body = route("Okul");
        body.put("userVehicleId", addVehicle(user));
        long id = json(create(user, body).andExpect(status().isCreated())).get("id").asLong();
        create(user, body).andExpect(status().isConflict());
        body.put("daysPerWeek", 9);
        create(user, body).andExpect(status().isBadRequest());
        EXTERNAL.routeReplies(500, "hata", 0);
        performAs(user, post("/api/me/routes/" + id + "/calculate")).andExpect(status().isServiceUnavailable());

        for (String secret : List.of("Gizli Ev", "40.987654", "29.012345", "39.923456")) {
            assertFalse(output.getAll().contains(secret), "Logda konum bilgisi var");
        }
    }

    private void expectInvalid(TestUser user, String key, Object value, String field) throws Exception {
        Map<String, Object> body = route("Rota");
        body.put(key, value);
        create(user, body).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"))
                .andExpect(jsonPath("$.fields", hasItem(field)));
    }

    private ResultActions create(TestUser user, Object body) throws Exception {
        return performAs(user, withJson(post("/api/me/routes"), body));
    }

    private long createRoute(TestUser user, String name) throws Exception {
        return json(create(user, route(name)).andExpect(status().isCreated())).get("id").asLong();
    }

    private void setLastUsed(long routeId, LocalDateTime lastUsedAt) {
        jdbcTemplate.update("UPDATE saved_routes SET last_used_at = ? WHERE id = ?", lastUsedAt, routeId);
    }

    private LocalDateTime lastUsed(long routeId) {
        return jdbcTemplate.queryForObject(
                "SELECT last_used_at FROM saved_routes WHERE id = ?", LocalDateTime.class, routeId);
    }

    private void assertRecentlyUsed(long routeId) {
        assertTrue(ChronoUnit.MINUTES.between(lastUsed(routeId), LocalDateTime.now()) < 2);
    }

    private static Map<String, Object> route(String name) {
        return new HashMap<>(Map.of("name", name, "origin", ORIGIN, "destination", DESTINATION));
    }

    private static Map<String, Object> point(String label, double lat, double lon) {
        return Map.of("label", label, "lat", lat, "lon", lon);
    }
}
