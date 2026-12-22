package com.yolhesaplayici.it;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.nullValue;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** İstatistik, ayarlar ve app-config (denetim kaydı: {@link AuditLogIT}). */
class AdminIT extends AbstractIntegrationTest {

    private static final String STATS = "/api/admin/stats";
    private static final String AUDIT_LOGS = "/api/admin/audit-logs";
    private static final String SETTINGS = "/api/admin/settings";
    private static final String APP_CONFIG = "/api/app-config";
    private static final Map<String, Object> ORIGIN = Map.of("lat", 41.0, "lon", 29.0, "label", "A");
    private static final Map<String, Object> DESTINATION = Map.of("lat", 39.9, "lon", 32.8, "label", "B");

    @Test
    @DisplayName("A1: dört yönetim ucu tokensız 401, USER ile 403")
    void a1UserAndGuestAreRejected() throws Exception {
        TestUser user = register();
        Map<String, Object> change = settings("max_route_stops", 3);

        for (String path : List.of(STATS, AUDIT_LOGS, SETTINGS)) {
            expectError(mockMvc.perform(get(path)), 401, "UNAUTHORIZED");
            expectError(performAs(user, get(path)), 403, "FORBIDDEN");
        }
        expectError(mockMvc.perform(withJson(put(SETTINGS), change)), 401, "UNAUTHORIZED");
        expectError(performAs(user, withJson(put(SETTINGS), change)), 403, "FORBIDDEN");
        assertEquals("8", storedSetting("max_route_stops"));
    }

    @Test
    @DisplayName("A2: ADMIN istatistiği görür; denetim kaydı ve ayarlar 403, SUPER_ADMIN hepsini görür")
    void a2AdminSeesOnlyStats() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser owner = createUserWithRole("SUPER_ADMIN");

        performAs(admin, get(STATS)).andExpect(status().isOk());
        expectError(performAs(admin, get(AUDIT_LOGS)), 403, "FORBIDDEN");
        expectError(performAs(admin, get(SETTINGS)), 403, "FORBIDDEN");
        expectError(performAs(admin, withJson(put(SETTINGS), settings("max_route_stops", 3))), 403, "FORBIDDEN");
        for (String path : List.of(STATS, AUDIT_LOGS, SETTINGS)) {
            performAs(owner, get(path)).andExpect(status().isOk());
        }
    }

    @Test
    @DisplayName("A3: sayılar doğru, boş günler 0, araçlar sayıya ve ada göre sıralı")
    void a3Stats() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser old = register();
        TestUser blocked = register();
        jdbcTemplate.update("UPDATE users SET created_at = CURRENT_DATE - 7 WHERE id = ?", old.id());
        jdbcTemplate.update("UPDATE users SET status = 'blocked' WHERE id = ?", blocked.id());
        jdbcTemplate.update("INSERT INTO vehicle_suggestions (user_id, brand_name, model_name, status) VALUES "
                + "(?, 'B', 'M', 'pending'), (?, 'B', 'N', 'pending'), (?, 'B', 'O', 'approved')",
                old.id(), old.id(), old.id());
        long second = insertTrim("Beta");
        long first = insertTrim("Alfa");
        long most = insertTrim("Zeta");
        long deleted = insertTrim("Silinen");
        addCalculations(most, 0, 2);
        addCalculations(most, 2, 1);
        addCalculations(second, 2, 1);
        addCalculations(first, 6, 1);
        addCalculations(first, 7, 5); // 7 günlük dönemin dışında
        addCalculations(deleted, 6, 4);
        jdbcTemplate.update("DELETE FROM trims WHERE id = ?", deleted);

        JsonNode stats = json(performAs(admin, get(STATS).param("days", "7")).andExpect(status().isOk())
                .andExpect(jsonPath("$.totalUsers").value(3))
                .andExpect(jsonPath("$.newUsersLast7Days").value(2))
                .andExpect(jsonPath("$.blockedUsers").value(1))
                .andExpect(jsonPath("$.pendingSuggestions").value(2))
                .andExpect(jsonPath("$.calculationsToday").value(2))
                .andExpect(jsonPath("$.calculationsInPeriod").value(9))
                .andExpect(jsonPath("$.days").value(7))
                .andExpect(jsonPath("$.dailyCalculations[*].count", contains(5, 0, 0, 0, 2, 0, 2)))
                .andExpect(jsonPath("$.topVehicles[*].modelName", contains("Zeta", "Alfa", "Beta")))
                .andExpect(jsonPath("$.topVehicles[*].count", contains(3, 1, 1)))
                .andExpect(jsonPath("$.topVehicles[0].trimId").value(most))
                .andExpect(jsonPath("$.topVehicles[0].brandName").value(TEST_BRAND_PREFIX + "Stat"))
                .andExpect(jsonPath("$.topVehicles[0].trimName").value("1.0"))
                .andExpect(jsonPath("$.topVehicles[0].year").value(2024)));
        assertEquals(LocalDate.now().minusDays(6).toString(), stats.at("/dailyCalculations/0/date").asText());
        assertEquals(LocalDate.now().toString(), stats.at("/dailyCalculations/6/date").asText());

        performAs(admin, get(STATS)).andExpect(status().isOk())
                .andExpect(jsonPath("$.days").value(30))
                .andExpect(jsonPath("$.dailyCalculations.length()").value(30))
                .andExpect(jsonPath("$.calculationsInPeriod").value(14));
        performAs(admin, get(STATS).param("days", "90")).andExpect(status().isOk());
    }

    @Test
    @DisplayName("A3: hiç hesaplama yokken seri sıfırlardan oluşur; dönem 7-90 dışında 400")
    void a3EmptyAndInvalidPeriod() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");

        performAs(admin, get(STATS).param("days", "7"))
                .andExpect(jsonPath("$.dailyCalculations[*].count", contains(0, 0, 0, 0, 0, 0, 0)))
                .andExpect(jsonPath("$.topVehicles.length()").value(0));
        for (String days : List.of("6", "91")) {
            expectError(performAs(admin, get(STATS).param("days", days)), 400, "INVALID_REQUEST")
                    .andExpect(jsonPath("$.fields", contains("days")));
        }
        expectError(performAs(admin, get(STATS).param("days", "abc")), 400, "INVALID_REQUEST");
    }

    @Test
    @DisplayName("A3: en çok kullanılan araç listesi 5 satırdır")
    void a3TopVehiclesAreLimited() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        for (String model : List.of("F", "E", "D", "C", "B", "A")) {
            addCalculations(insertTrim(model), 0, 1);
        }

        performAs(admin, get(STATS))
                .andExpect(jsonPath("$.topVehicles[*].modelName", contains("A", "B", "C", "D", "E")));
    }

    @Test
    @DisplayName("A9: araç sınırı 2 yapılınca üçüncü araç 409; sınır sayının altına inse de mevcut araçlar durur")
    void a9VehicleLimit() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");
        TestUser user = register();
        addVehicle(user);
        addVehicle(user);

        update(owner, settings("max_vehicles_per_user", 2)).andExpect(status().isOk());
        expectVehicleLimit(user, "En fazla 2 araç ekleyebilirsiniz");
        update(owner, settings("max_vehicles_per_user", 1)).andExpect(status().isOk());
        expectVehicleLimit(user, "En fazla 1 araç ekleyebilirsiniz");
        assertEquals(2, countRows("user_vehicles", "user_id", user.id()));

        update(owner, settings("max_vehicles_per_user", 3)).andExpect(status().isOk());
        addVehicle(user);
    }

    @Test
    @DisplayName("A10: durak sınırı 3 iken 4 duraklı hesap ve rota kaydı 400, dış servise istek gitmez")
    void a10StopLimit() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");
        TestUser user = register();
        long vehicleId = addVehicle(user);
        long routeId = json(performAs(user, withJson(post("/api/me/routes"), route("Eski", 4, vehicleId)))
                .andExpect(status().isCreated())).get("id").asLong();

        update(owner, settings("max_route_stops", 3)).andExpect(status().isOk());

        expectStopLimit(mockMvc.perform(withJson(post("/api/calculate/route-cost"), calculation(4))
                .with(from(uniqueIp()))));
        expectStopLimit(performAs(user, withJson(post("/api/me/routes"), route("Yeni", 4, vehicleId))));
        expectStopLimit(performAs(user, withJson(put("/api/me/routes/" + routeId), route("Eski", 4, vehicleId))));
        assertEquals(List.of(), EXTERNAL.requests());
        assertEquals(1, countRows("saved_routes", "user_id", user.id()));

        mockMvc.perform(withJson(post("/api/calculate/route-cost"), calculation(3)).with(from(uniqueIp())))
                .andExpect(status().isOk());
        performAs(user, withJson(post("/api/me/routes"), route("Yeni", 3, vehicleId)))
                .andExpect(status().isCreated());
        // Sınırdan önce kaydedilmiş rota kullanılmaya devam eder
        performAs(user, get("/api/me/routes/" + routeId)).andExpect(jsonPath("$.stops.length()").value(4));
        performAs(user, post("/api/me/routes/" + routeId + "/calculate")).andExpect(status().isOk());
    }

    @Test
    @DisplayName("A11: fiyat eskime günü 1 iken iki günlük fiyat güncel değil")
    void a11FuelPriceMaxAge() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");
        jdbcTemplate.update("UPDATE fuel_prices SET updated_at = LOCALTIMESTAMP - INTERVAL '2 days'");
        mockMvc.perform(get("/api/fuel/prices/diesel")).andExpect(jsonPath("$.stale").value(false));

        update(owner, settings("fuel_price_max_age_days", 1)).andExpect(status().isOk());

        mockMvc.perform(get("/api/fuel/prices/diesel")).andExpect(jsonPath("$.stale").value(true));
        performAs(owner, get("/api/admin/fuel/prices")).andExpect(jsonPath("$.maxAgeDays").value(1));
        mockMvc.perform(withJson(post("/api/calculate/route-cost"), calculation(0)).with(from(uniqueIp())))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.fuel.priceStale").value(true));
    }

    @Test
    @DisplayName("A12: biri hatalı iki ayar 400, ikisi de değişmez; aynı değer kayıt oluşturmaz")
    void a12InvalidAndUnchangedSettings() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");

        for (Object invalid : List.of(0, 21, 5.5)) {
            expectInvalidSetting(update(owner, settings("max_route_stops", 3, "max_vehicles_per_user", invalid)),
                    "max_vehicles_per_user");
        }
        expectInvalidSetting(update(owner, settings("max_route_stops", 3, "bilinmeyen", 1)), "bilinmeyen");
        expectInvalidSetting(update(owner, settings("max_route_stops", 3, "max_route_stops", 4)), "max_route_stops");
        for (String body : List.of("{}", "{\"settings\":[]}", "{\"settings\":[null]}",
                "{\"settings\":[{\"key\":\"max_route_stops\"}]}", "{\"settings\":[{\"value\":3}]}",
                "{\"settings\":[{\"key\":\"max_route_stops\",\"value\":\"üç\"}]}")) {
            expectError(performAs(owner, put(SETTINGS).contentType(MediaType.APPLICATION_JSON).content(body)),
                    400, "INVALID_REQUEST");
        }
        update(owner, settings("max_route_stops", 8, "max_vehicles_per_user", 5)).andExpect(status().isOk())
                .andExpect(jsonPath("$[0].updatedByName", nullValue()));

        assertEquals("8", storedSetting("max_route_stops"));
        assertEquals("5", storedSetting("max_vehicles_per_user"));
        assertEquals(0, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM audit_logs WHERE action = 'SETTING_CHANGED'", Integer.class));
    }

    @Test
    @DisplayName("Ayar listesi: sabit sıra, aralık, güncelleyen; satırı silinmiş veya bozuk ayarda varsayılan")
    void settingsList() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");
        update(owner, settings("calculation_stats_retention_months", 6)).andExpect(status().isOk());
        jdbcTemplate.update("DELETE FROM app_settings WHERE setting_key = 'max_vehicles_per_user'");
        jdbcTemplate.update("UPDATE app_settings SET setting_value = 'bozuk' WHERE setting_key = 'max_route_stops'");
        appSettingsService.evict();

        performAs(owner, get(SETTINGS)).andExpect(status().isOk())
                .andExpect(jsonPath("$[*].key", contains("max_vehicles_per_user", "max_route_stops",
                        "fuel_price_max_age_days", "calculation_stats_retention_months")))
                .andExpect(jsonPath("$[*].value", contains(5, 8, 7, 6)))
                .andExpect(jsonPath("$[*].defaultValue", contains(5, 8, 7, 12)))
                .andExpect(jsonPath("$[*].min", contains(1, 1, 1, 1)))
                .andExpect(jsonPath("$[*].max", contains(20, 8, 90, 36)))
                .andExpect(jsonPath("$[0].updatedAt", nullValue()))
                .andExpect(jsonPath("$[3].updatedAt").isNotEmpty())
                .andExpect(jsonPath("$[3].updatedByName").value("Test Kullanıcısı"));

        update(owner, settings("max_vehicles_per_user", 4)).andExpect(status().isOk())
                .andExpect(jsonPath("$[0].value").value(4));
        assertEquals("4", storedSetting("max_vehicles_per_user"));
    }

    @Test
    @DisplayName("A13: app-config misafire açıktır ve güncel değerleri verir")
    void a13AppConfig() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");
        mockMvc.perform(get(APP_CONFIG)).andExpect(status().isOk())
                .andExpect(content().json("{\"maxVehiclesPerUser\":5,\"maxRouteStops\":8}", true));

        update(owner, settings("max_vehicles_per_user", 7, "max_route_stops", 2)).andExpect(status().isOk());

        mockMvc.perform(get(APP_CONFIG)).andExpect(status().isOk())
                .andExpect(content().json("{\"maxVehiclesPerUser\":7,\"maxRouteStops\":2}", true));
        performAs(register(), get(APP_CONFIG)).andExpect(status().isOk());
        expectError(mockMvc.perform(put(APP_CONFIG)), 401, "UNAUTHORIZED");
    }

    @Test
    @DisplayName("A14: bakım, ayardaki süreden eski istatistiği ve 12 aydan eski denetim kaydını siler")
    void a14Cleanup() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");
        update(owner, settings("calculation_stats_retention_months", 2)).andExpect(status().isOk());
        for (String age : List.of("2 months 1 hour", "1 month")) {
            jdbcTemplate.update("INSERT INTO route_calculations (distance_km, fuel_cost_tl, total_cost_tl, created_at) "
                    + "VALUES (1, 1, 1, LOCALTIMESTAMP - CAST(? AS INTERVAL))", age);
        }
        jdbcTemplate.update("DELETE FROM audit_logs");
        for (String age : List.of("12 months 1 hour", "11 months")) {
            jdbcTemplate.update("INSERT INTO audit_logs (action, created_at) "
                    + "VALUES ('LOGIN', LOCALTIMESTAMP - CAST(? AS INTERVAL))", age);
        }

        cleanup().andExpect(jsonPath("$.deletedCalculations").value(1))
                .andExpect(jsonPath("$.deletedAuditLogs").value(1));
        cleanup().andExpect(jsonPath("$.deletedCalculations").value(0))
                .andExpect(jsonPath("$.deletedAuditLogs").value(0));

        assertEquals(1, jdbcTemplate.queryForObject("SELECT COUNT(*) FROM route_calculations", Integer.class));
        assertEquals(1, jdbcTemplate.queryForObject("SELECT COUNT(*) FROM audit_logs", Integer.class));
    }

    // --- yardımcılar ---

    /** @param keysAndValues sırayla anahtar, değer, anahtar, değer... */
    private static Map<String, Object> settings(Object... keysAndValues) {
        List<Map<String, Object>> items = new ArrayList<>();
        for (int i = 0; i < keysAndValues.length; i += 2) {
            items.add(Map.of("key", keysAndValues[i], "value", keysAndValues[i + 1]));
        }
        return Map.of("settings", items);
    }

    private ResultActions update(TestUser user, Map<String, Object> body) throws Exception {
        return performAs(user, withJson(put(SETTINGS), body));
    }

    private ResultActions cleanup() throws Exception {
        return mockMvc.perform(post("/api/internal/maintenance/cleanup")
                .header("X-Maintenance-Token", MAINTENANCE_TOKEN)).andExpect(status().isOk());
    }

    private static ResultActions expectError(ResultActions result, int status, String code) throws Exception {
        return result.andExpect(status().is(status)).andExpect(jsonPath("$.error").value(code));
    }

    private static void expectInvalidSetting(ResultActions result, String key) throws Exception {
        expectError(result, 400, "INVALID_REQUEST").andExpect(jsonPath("$.fields", contains(key)));
    }

    private static void expectStopLimit(ResultActions result) throws Exception {
        expectError(result, 400, "INVALID_REQUEST")
                .andExpect(jsonPath("$.fields", contains("stops")))
                .andExpect(jsonPath("$.message").value("En fazla 3 ara durak eklenebilir"));
    }

    private void expectVehicleLimit(TestUser user, String message) throws Exception {
        expectError(performAs(user, withJson(post("/api/me/vehicles"),
                Map.of("trimId", anyTrimId("diesel"), "activeFuelType", "diesel"))), 409, "MAX_VEHICLE_LIMIT_REACHED")
                .andExpect(jsonPath("$.message").value(message));
    }

    private String storedSetting(String key) {
        return jdbcTemplate.queryForObject(
                "SELECT setting_value FROM app_settings WHERE setting_key = ?", String.class, key);
    }

    private static List<Map<String, Object>> stops(int count) {
        List<Map<String, Object>> stops = new ArrayList<>();
        for (int i = 0; i < count; i++) {
            stops.add(Map.of("lat", 40.9 - i * 0.1, "lon", 30.0 + i * 0.1, "label", "Durak " + i));
        }
        return stops;
    }

    private Map<String, Object> calculation(int stopCount) {
        return Map.of("origin", ORIGIN, "destination", DESTINATION, "stops", stops(stopCount),
                "vehicle", Map.of("trimId", anyTrimId("diesel"), "activeFuelType", "diesel"));
    }

    private static Map<String, Object> route(String name, int stopCount, long vehicleId) {
        return new HashMap<>(Map.of("name", name, "origin", ORIGIN, "destination", DESTINATION,
                "stops", stops(stopCount), "userVehicleId", vehicleId));
    }

    /** Test markasında verilen modelle bir donanım ekler. */
    private long insertTrim(String modelName) {
        jdbcTemplate.update("INSERT INTO brands (name) SELECT ? WHERE NOT EXISTS (SELECT 1 FROM brands WHERE name = ?)",
                TEST_BRAND_PREFIX + "Stat", TEST_BRAND_PREFIX + "Stat");
        return jdbcTemplate.queryForObject("""
                WITH new_model AS (
                    INSERT INTO models (brand_id, name) SELECT id, ? FROM brands WHERE name = ? RETURNING id)
                INSERT INTO trims (model_id, trim_name, year, engine_fuel_type, data_source)
                SELECT id, '1.0', 2024, 'petrol', 'manual' FROM new_model RETURNING id""",
                Long.class, modelName, TEST_BRAND_PREFIX + "Stat");
    }

    /** @param daysAgo 0 bugün; günün ilk anına yazılır, böylece gün sınırı da denenir */
    private void addCalculations(long trimId, int daysAgo, int count) {
        for (int i = 0; i < count; i++) {
            jdbcTemplate.update("INSERT INTO route_calculations (trim_id, distance_km, fuel_cost_tl, total_cost_tl, "
                    + "created_at) VALUES (?, 1, 1, 1, ?)", trimId, LocalDate.now().minusDays(daysAgo).atStartOfDay());
        }
    }
}
