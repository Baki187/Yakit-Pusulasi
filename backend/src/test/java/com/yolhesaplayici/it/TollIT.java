package com.yolhesaplayici.it;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.nullValue;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Tarifeler testte eklenir: ortak temizlik, users tablosuna bağlı tarife tablolarını da boşaltır. */
@ExtendWith(OutputCaptureExtension.class)
class TollIT extends AbstractIntegrationTest {

    private static final String TOLLS = "/api/tolls";
    private static final String ADMIN_TOLLS = "/api/admin/tolls";
    private static final String ADMIN_POINTS = ADMIN_TOLLS + "/points";
    private static final String ADMIN_ROADS = ADMIN_TOLLS + "/roads";

    private long bridgeId;
    private long roadId;

    @BeforeEach
    void insertTariffs() {
        bridgeId = insertId("INSERT INTO toll_points (name, type, latitude, longitude, price_tl, tariff_date) "
                + "VALUES ('Deneme Köprüsü', 'bridge', 41.05, 29.0, 59, '2026-01-01') RETURNING id");
        roadId = insertId("INSERT INTO toll_roads (name, road_ref, full_price_tl, length_km, tariff_date) "
                + "VALUES ('Deneme Otoyolu', 'O-4', 100, 111.2, '2026-07-01') RETURNING id");
        tollTariffCache.evict();
    }

    @Test
    @DisplayName("G1: köprüden geçen gidiş-dönüşte her yön ayrı kalem; toplam = yakıt + geçiş; konum loglanmaz")
    void g1RoundTripOverBridge(CapturedOutput output) throws Exception {
        EXTERNAL.routeReplies(200, bridgeRoute(), 0);
        Map<String, Object> body = request();
        body.put("roundTrip", true);

        JsonNode result = json(calculate(body).andExpect(status().isOk())
                .andExpect(jsonPath("$.tolls[*].direction", contains("OUTBOUND", "RETURN")))
                .andExpect(jsonPath("$.tolls[*].type", contains("BRIDGE", "BRIDGE")))
                .andExpect(jsonPath("$.tolls[0].name").value("Deneme Köprüsü"))
                .andExpect(jsonPath("$.tolls[0].amountTl").value(59.0))
                .andExpect(jsonPath("$.tolls[0].estimated").value(true))
                .andExpect(jsonPath("$.tolls[0].distanceKm", nullValue()))
                .andExpect(jsonPath("$.tolls[0].tariffDate").value("2026-01-01"))
                .andExpect(jsonPath("$.tollCostTl").value(118.0))
                .andExpect(jsonPath("$.tollsIncluded").value(true))
                .andExpect(jsonPath("$.tollsPartial").value(false)));

        assertMoney(decimal(result, "fuelCostTl").add(new BigDecimal("118")), decimal(result, "totalCostTl"));
        assertFalse(output.getAll().contains("41.0987"), "Logda rota geometrisi var");
    }

    @Test
    @DisplayName("G2: otoyolun yarısını kullanan rota tam parkur ücretinin yarısını öder")
    void g2HalfOfRoad() throws Exception {
        EXTERNAL.routeReplies(200, roadRoute(), 0);

        calculate(request()).andExpect(status().isOk())
                .andExpect(jsonPath("$.tolls.length()").value(1))
                .andExpect(jsonPath("$.tolls[0].type").value("HIGHWAY"))
                .andExpect(jsonPath("$.tolls[0].amountTl").value(50.0))
                .andExpect(jsonPath("$.tolls[0].distanceKm").value(55.6))
                .andExpect(jsonPath("$.tolls[0].tariffDate").value("2026-07-01"))
                .andExpect(jsonPath("$.tollCostTl").value(50.0));
    }

    @Test
    @DisplayName("G3: ücretli geçişi olmayan rotada kalem yok, tollsIncluded true; adım geometrisi yoksa tollsPartial")
    void g3NoTolls() throws Exception {
        EXTERNAL.routeReplies(200, route("D-100", 41.2, 41.7), 0);
        calculate(request()).andExpect(status().isOk())
                .andExpect(jsonPath("$.tolls.length()").value(0))
                .andExpect(jsonPath("$.tollCostTl").value(0.0))
                .andExpect(jsonPath("$.tollsIncluded").value(true))
                .andExpect(jsonPath("$.tollsPartial").value(false));

        EXTERNAL.routeReplies(200, FakeExternalServices.ROUTE, 0);
        calculate(request()).andExpect(status().isOk())
                .andExpect(jsonPath("$.tolls.length()").value(0))
                .andExpect(jsonPath("$.tollsPartial").value(true));
    }

    @Test
    @DisplayName("G4: kişi başı tutar, istatistik ve kayıtlı rotanın aylık maliyeti geçiş ücretini içerir")
    void g4TollsAreInDerivedCosts() throws Exception {
        TestUser user = register();
        EXTERNAL.routeReplies(200, bridgeRoute(), 0);
        long routeId = json(performAs(user, withJson(post("/api/me/routes"), Map.of("name", "İş",
                "origin", Map.of("lat", 41.0, "lon", 29.0, "label", "Ev"),
                "destination", Map.of("lat", 41.1, "lon", 29.0, "label", "İş"),
                "userVehicleId", addVehicle(user), "passengerCount", 2, "daysPerWeek", 5)))
                .andExpect(status().isCreated())).get("id").asLong();

        JsonNode response = json(performAs(user, post("/api/me/routes/" + routeId + "/calculate"))
                .andExpect(status().isOk()));

        JsonNode result = response.get("result");
        BigDecimal total = decimal(result, "totalCostTl");
        assertMoney(decimal(result, "fuelCostTl").add(new BigDecimal("59")), total);
        assertMoney(total.divide(BigDecimal.valueOf(2), 2, RoundingMode.HALF_UP), decimal(result, "perPersonTl"));
        assertMoney(total.multiply(BigDecimal.valueOf(5 * 52)).divide(BigDecimal.valueOf(12), 2, RoundingMode.HALF_UP),
                decimal(response, "monthlyCostTl"));
        Map<String, Object> stats = jdbcTemplate.queryForMap(
                "SELECT toll_cost_tl, total_cost_tl FROM route_calculations WHERE user_id = ?", user.id());
        assertMoney(new BigDecimal("59"), (BigDecimal) stats.get("toll_cost_tl"));
        assertMoney(total, (BigDecimal) stats.get("total_cost_tl"));
    }

    @Test
    @DisplayName("G5: fiyat değişince hemen sonraki hesaplama yeni fiyatı kullanır; güncelleyen kaydedilir")
    void g5PriceChangeIsImmediate() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        EXTERNAL.routeReplies(200, bridgeRoute(), 0);
        calculate(request()).andExpect(jsonPath("$.tollCostTl").value(59.0)); // önbellek dolar

        performAs(admin, withJson(put(ADMIN_POINTS + "/" + bridgeId), point("Deneme Köprüsü", "75.5")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(bridgeId))
                .andExpect(jsonPath("$.priceTl").value(75.5))
                .andExpect(jsonPath("$.updatedAt").isNotEmpty())
                .andExpect(jsonPath("$.updatedBy.id").value(admin.id()))
                .andExpect(jsonPath("$.updatedBy.displayName").value("Test Kullanıcısı"))
                .andExpect(jsonPath("$.updatedBy.email").doesNotExist());
        calculate(request()).andExpect(jsonPath("$.tollCostTl").value(75.5));

        EXTERNAL.routeReplies(200, roadRoute(), 0);
        performAs(admin, withJson(put(ADMIN_ROADS + "/" + roadId), road(Map.of("fullPriceTl", 200))))
                .andExpect(status().isOk());
        calculate(request()).andExpect(jsonPath("$.tollCostTl").value(100.0));
    }

    @Test
    @DisplayName("G5: yeni kayıt 201 ve hesaplamada kullanılır; PUT gönderilmeyen alanı temizler; olmayan kayıt 404")
    void g5CreateAndReplace() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        calculate(request()); // önbellek dolar
        performAs(admin, withJson(post(ADMIN_POINTS), point("  İkinci Köprü ", "10")))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.name").value("İkinci Köprü"));
        EXTERNAL.routeReplies(200, bridgeRoute(), 0);
        calculate(request()).andExpect(jsonPath("$.tollCostTl").value(69.0));

        long id = json(performAs(admin, withJson(post(ADMIN_ROADS), road(Map.of("name", "Yeni Yol",
                "namePattern", "Yeni", "minLat", 40, "maxLat", 41.98765432, "minLng", 28, "maxLng", 30))))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.maxLat").value(41.987654))).get("id").asLong();
        performAs(admin, withJson(put(ADMIN_ROADS + "/" + id), road(Map.of("name", "YENİ YOL"))))
                .andExpect(status().isOk()) // kendi adının harfini değiştirmek serbest
                .andExpect(jsonPath("$.namePattern", nullValue()))
                .andExpect(jsonPath("$.maxLat", nullValue()));

        for (MockHttpServletRequestBuilder missing : List.of(
                withJson(put(ADMIN_POINTS + "/999999"), point("Yok", "1")), delete(ADMIN_POINTS + "/999999"),
                withJson(put(ADMIN_ROADS + "/999999"), road(Map.of("name", "Yok"))), delete(ADMIN_ROADS + "/999999"))) {
            performAs(admin, missing).andExpect(status().isNotFound())
                    .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"));
        }
    }

    @Test
    @DisplayName("G6: silinen kayıt pasif olur; herkese açık listede ve hesaplamada yok, yönetici listesinde var")
    void g6DeleteDeactivates() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        EXTERNAL.routeReplies(200, bridgeRoute(), 0);
        calculate(request()).andExpect(jsonPath("$.tolls.length()").value(1));

        performAs(admin, delete(ADMIN_POINTS + "/" + bridgeId)).andExpect(status().isNoContent());
        performAs(admin, delete(ADMIN_ROADS + "/" + roadId)).andExpect(status().isNoContent());

        calculate(request()).andExpect(jsonPath("$.tolls.length()").value(0));
        EXTERNAL.routeReplies(200, roadRoute(), 0);
        calculate(request()).andExpect(jsonPath("$.tolls.length()").value(0));
        mockMvc.perform(get(TOLLS)).andExpect(status().isOk())
                .andExpect(jsonPath("$.points.length()").value(0))
                .andExpect(jsonPath("$.roads.length()").value(0));
        performAs(admin, get(ADMIN_TOLLS)).andExpect(status().isOk())
                .andExpect(jsonPath("$.points[0].id").value(bridgeId))
                .andExpect(jsonPath("$.points[0].active").value(false))
                .andExpect(jsonPath("$.points[0].updatedBy.id").value(admin.id()))
                .andExpect(jsonPath("$.roads[0].id").value(roadId))
                .andExpect(jsonPath("$.roads[0].active").value(false));
    }

    @Test
    @DisplayName("G7: yönetim uçları misafire 401, USER'a 403; misafir tarifeleri okur")
    void g7Authorization() throws Exception {
        TestUser user = register();
        for (MockHttpServletRequestBuilder request : List.of(get(ADMIN_TOLLS),
                withJson(post(ADMIN_POINTS), point("Yeni", "1")),
                withJson(put(ADMIN_POINTS + "/" + bridgeId), point("Yeni", "1")),
                delete(ADMIN_POINTS + "/" + bridgeId),
                withJson(post(ADMIN_ROADS), road(Map.of("name", "Yeni"))),
                withJson(put(ADMIN_ROADS + "/" + roadId), road(Map.of("name", "Yeni"))),
                delete(ADMIN_ROADS + "/" + roadId))) {
            mockMvc.perform(request).andExpect(status().isUnauthorized());
            performAs(user, request).andExpect(status().isForbidden())
                    .andExpect(jsonPath("$.error").value("FORBIDDEN"));
        }

        mockMvc.perform(get(TOLLS)).andExpect(status().isOk())
                .andExpect(jsonPath("$.points[0].name").value("Deneme Köprüsü"))
                .andExpect(jsonPath("$.points[0].type").value("bridge"))
                .andExpect(jsonPath("$.points[0].priceTl").value(59.0))
                .andExpect(jsonPath("$.points[0].tariffDate").value("2026-01-01"))
                .andExpect(jsonPath("$.points[0].id").doesNotExist())
                .andExpect(jsonPath("$.roads[0].name").value("Deneme Otoyolu"))
                .andExpect(jsonPath("$.roads[0].fullPriceTl").value(100.0))
                .andExpect(jsonPath("$.roads[0].lengthKm").value(111.2));
    }

    @Test
    @DisplayName("G8: aynı ad (farklı harf) 409; eşleme alanları boş, ters sınır ve geçersiz alanlar 400")
    void g8InvalidRequests() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        expectError(admin, withJson(post(ADMIN_POINTS), point("deneme köprüsü", "1")), 409, "TOLL_NAME_EXISTS");
        expectError(admin, withJson(post(ADMIN_ROADS), road(Map.of("name", " DENEME otoyolu"))),
                409, "TOLL_NAME_EXISTS");
        // Ad yalnızca kendi türü içinde benzersizdir
        long other = json(performAs(admin, withJson(post(ADMIN_POINTS), point("Deneme Otoyolu", "1")))
                .andExpect(status().isCreated())).get("id").asLong();
        expectError(admin, withJson(put(ADMIN_POINTS + "/" + other), point("Deneme KÖPRÜSÜ", "1")),
                409, "TOLL_NAME_EXISTS");

        Map<String, Object> unmatchable = road(Map.of("name", "Yeni", "namePattern", " "));
        for (String ref : List.of("", " , ")) {
            unmatchable.put("roadRef", ref);
            expectInvalid(admin, post(ADMIN_ROADS), unmatchable, "roadRef");
        }
        expectInvalid(admin, post(ADMIN_ROADS), road(Map.of("name", "Yeni", "minLat", 41, "maxLat", 40)), "minLat");
        expectInvalid(admin, put(ADMIN_ROADS + "/" + roadId), road(Map.of("minLng", 29, "maxLng", 29.0000001)),
                "minLng");
        expectInvalid(admin, post(ADMIN_ROADS), road(Map.of("name", "Yeni", "lengthKm", 1.9)), "lengthKm");
        expectInvalid(admin, post(ADMIN_ROADS), road(Map.of("name", "Yeni", "namePattern", "ab")), "namePattern");
        expectInvalid(admin, post(ADMIN_POINTS), point("Yeni", "100000.01"), "priceTl");
        expectInvalid(admin, post(ADMIN_POINTS), point("Yeni", "-1"), "priceTl");
        for (Map.Entry<String, Object> invalid : Map.<String, Object>of("type", "ferry", "detectionRadiusM", 49,
                "latitude", 90.1, "name", " ").entrySet()) {
            Map<String, Object> body = point("Yeni", "1");
            body.put(invalid.getKey(), invalid.getValue());
            expectInvalid(admin, post(ADMIN_POINTS), body, invalid.getKey());
        }

        assertEquals(1, jdbcTemplate.queryForObject("SELECT COUNT(*) FROM toll_roads WHERE min_lng IS NULL",
                Integer.class));
    }

    // --- yardımcılar ---

    private long insertId(String sql) {
        return jdbcTemplate.queryForObject(sql, Long.class);
    }

    private void expectInvalid(TestUser admin, MockHttpServletRequestBuilder request, Map<String, Object> body,
                               String field) throws Exception {
        expectError(admin, withJson(request, body), 400, "INVALID_REQUEST")
                .andExpect(jsonPath("$.fields", contains(field)));
    }

    private ResultActions expectError(TestUser admin, MockHttpServletRequestBuilder request, int status, String code)
            throws Exception {
        return performAs(admin, request).andExpect(status().is(status)).andExpect(jsonPath("$.error").value(code));
    }

    private static Map<String, Object> point(String name, String price) {
        return new HashMap<>(Map.of("name", name, "type", "bridge", "latitude", 41.05, "longitude", 29.0,
                "detectionRadiusM", 300, "priceTl", new BigDecimal(price), "tariffDate", "2026-12-01", "active", true));
    }

    private static Map<String, Object> road(Map<String, Object> overrides) {
        Map<String, Object> body = new HashMap<>(Map.of("name", "Deneme Otoyolu", "roadRef", "O-4",
                "fullPriceTl", 100, "lengthKm", 111.2, "tariffDate", "2026-12-01", "active", true));
        body.putAll(overrides);
        return body;
    }

    private Map<String, Object> request() {
        return new HashMap<>(Map.of("origin", Map.of("lat", 41.0, "lon", 29.0),
                "destination", Map.of("lat", 41.5, "lon", 29.0),
                "vehicle", Map.of("trimId", anyTrimId("diesel"), "activeFuelType", "diesel")));
    }

    private ResultActions calculate(Map<String, Object> body) throws Exception {
        return mockMvc.perform(withJson(post("/api/calculate/route-cost"), body).with(from(uniqueIp())));
    }

    /** Köprü (41.05) iki rota noktasının arasında kalır. */
    private static String bridgeRoute() {
        return route("D-100", 41.0, 41.0987);
    }

    /** Köprüden geçmeden O-4'te yarım enlem derecesi (55,60 km) */
    private static String roadRoute() {
        return route("O-4;E80", 41.2, 41.7);
    }

    /** 29. boylam boyunca kuzeye tek adımlık rota */
    private static String route(String ref, double fromLat, double toLat) {
        String geometry = "{\"type\":\"LineString\",\"coordinates\":[[29.0," + fromLat + "],[29.0," + toLat + "]]}";
        return "{\"code\":\"Ok\",\"routes\":[{\"distance\":50000,\"duration\":1800,\"geometry\":" + geometry
                + ",\"legs\":[{\"steps\":[{\"distance\":50000,\"duration\":1800,\"name\":\"Yol\",\"ref\":\"" + ref
                + "\",\"geometry\":" + geometry + "}]}]}]}";
    }

    private static BigDecimal decimal(JsonNode node, String field) {
        return node.get(field).decimalValue();
    }

    private static void assertMoney(BigDecimal expected, BigDecimal actual) {
        assertEquals(0, expected.compareTo(actual), expected + " bekleniyordu, " + actual + " geldi");
    }
}
