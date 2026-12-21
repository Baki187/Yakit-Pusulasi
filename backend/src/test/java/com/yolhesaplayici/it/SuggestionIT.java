package com.yolhesaplayici.it;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

import java.util.Locale;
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

class SuggestionIT extends AbstractIntegrationTest {

    private static final String BRAND = TEST_BRAND_PREFIX + "Togg";
    private static final Map<String, Object> ELECTRIC_TRIM = Map.of("trimName", "T10X V2", "year", 2024,
            "enginePowerHp", 218, "engineFuelType", "electric", "consumptionCityL100km", 16.9,
            "consumptionHighwayL100km", 19.5, "electricRangeKm", 523, "co2GKm", 0);

    @Test
    @DisplayName("V6: öneri gönderilir, tüketim tipli saklanır, kullanıcı yalnızca kendi önerilerini görür")
    void v6UserSeesOnlyOwnSuggestions() throws Exception {
        TestUser user = register();
        TestUser other = register();
        long first = json(performAs(user, withJson(post("/api/vehicles/suggestions"), Map.of(
                "brandName", " " + BRAND + " ", "modelName", "T10X", "year", 2024, "engineInfo", "160 kW",
                "fuelType", "electric", "consumption", Map.of("cityL100km", 16.855))))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.brandName").value(BRAND))
                .andExpect(jsonPath("$.status").value("pending"))
                .andExpect(jsonPath("$.consumption.cityL100km").value(16.86))
                .andExpect(jsonPath("$.userId").doesNotExist())).get("id").asLong();
        long second = submit(user);
        submit(other);

        performAs(user, get("/api/me/suggestions"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[*].id", contains((int) second, (int) first))) // yeniden eskiye
                .andExpect(jsonPath("$[1].consumption.cityL100km").value(16.86))
                .andExpect(jsonPath("$[1].consumption.highwayL100km", nullValue()));
    }

    @Test
    @DisplayName("V6: 6. bekleyen öneri 409; biri incelenince yeniden gönderilebilir")
    void v6SixthPendingSuggestionIsRejected() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();
        long first = submit(user);
        for (int i = 0; i < 4; i++) {
            submit(user);
        }

        performAs(user, withJson(post("/api/vehicles/suggestions"), Map.of("brandName", BRAND, "modelName", "T10F")))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("SUGGESTION_LIMIT_REACHED"));

        reject(admin, first, Map.of("adminNote", "Katalogda var")).andExpect(status().isOk());
        submit(user);
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "{\"modelName\":\"M\"}", "{\"brandName\":\" \",\"modelName\":\"M\"}", "{\"brandName\":\"B\"}",
            "{\"brandName\":\"B\",\"modelName\":\"M\",\"fuelType\":\"lpg\"}",
            "{\"brandName\":\"B\",\"modelName\":\"M\",\"consumption\":{\"cityL100km\":0}}",
            "{\"brandName\":\"B\",\"modelName\":\"M\",\"consumption\":{\"electricKwh100km\":60.01}}"})
    @DisplayName("V6: geçersiz öneri 400")
    void v6InvalidSuggestionIsRejected(String body) throws Exception {
        TestUser user = register();

        performAs(user, post("/api/vehicles/suggestions").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
        assertEquals(0, countRows("vehicle_suggestions", "user_id", user.id()));
    }

    @Test
    @DisplayName("V7: onay yeni marka, model ve donanım oluşturur; tekrar inceleme 409")
    void v7ApproveAddsTrimToCatalog() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();
        long suggestionId = submit(user);

        JsonNode approved = json(approve(admin, suggestionId, BRAND, "T10X").andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("approved"))
                .andExpect(jsonPath("$.adminNote").value("Eklendi"))
                .andExpect(jsonPath("$.reviewedAt").isNotEmpty())
                .andExpect(jsonPath("$.submittedBy.id").value(user.id()))
                .andExpect(jsonPath("$.submittedBy.displayName").value("Test Kullanıcısı"))
                .andExpect(jsonPath("$.reviewedBy.id").value(admin.id())));
        assertFalse(approved.toString().contains("@"), "Yanıt e-posta içermemeli");

        long trimId = approved.get("approvedTrimId").asLong();
        Map<String, Object> trim = jdbcTemplate.queryForMap("""
                SELECT b.name AS brand, b.country, m.name AS model, t.trim_name, t.data_source, t.verified
                FROM trims t JOIN models m ON m.id = t.model_id JOIN brands b ON b.id = m.brand_id WHERE t.id = ?
                """, trimId);
        assertEquals(Map.of("brand", BRAND, "country", "Türkiye", "model", "T10X", "trim_name", "T10X V2",
                "data_source", "user", "verified", true), trim);
        performAs(user, get("/api/me/suggestions")).andExpect(jsonPath("$[0].approvedTrimId").value(trimId));

        for (ResultActions again : new ResultActions[]{approve(admin, suggestionId, BRAND, "T10X"),
                reject(admin, suggestionId, Map.of("adminNote", "Vazgeçildi"))}) {
            again.andExpect(status().isConflict())
                    .andExpect(jsonPath("$.error").value("SUGGESTION_ALREADY_REVIEWED"));
        }
        assertEquals(1, trimCount());
    }

    @Test
    @DisplayName("V7: marka ve model farklı harfle yazılsa da var olan kayda eklenir")
    void v7ApproveReusesExistingBrandAndModel() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();
        approve(admin, submit(user), BRAND, "T10X").andExpect(status().isOk());

        approve(admin, submit(user), " " + BRAND.toLowerCase(Locale.ROOT) + " ", "t10x").andExpect(status().isOk());

        assertEquals(1, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM brands WHERE LOWER(name) = LOWER(?)", Integer.class, BRAND));
        assertEquals(1, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM models m JOIN brands b ON b.id = m.brand_id WHERE b.name = ?",
                Integer.class, BRAND));
        assertEquals(2, trimCount());
    }

    @Test
    @DisplayName("V7: donanım verisi eksikse 400; öneri bekler, katalog değişmez")
    void v7InvalidTrimLeavesSuggestionPending() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        long suggestionId = submit(register());

        performAs(admin, withJson(put("/api/admin/suggestions/" + suggestionId + "/approve"),
                Map.of("brandName", BRAND, "modelName", "T10X", "trim", Map.of("engineFuelType", "electric"))))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));

        performAs(admin, get("/api/admin/suggestions")).andExpect(jsonPath("$.content[0].id").value(suggestionId));
        assertEquals(0, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM brands WHERE name = ?", Integer.class, BRAND));
    }

    @Test
    @DisplayName("V8: notsuz ret 400, öneri bekler; notlu ret 200")
    void v8RejectRequiresNote() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();
        long suggestionId = submit(user);

        for (Map<String, String> body : new Map[]{Map.of(), Map.of("adminNote", "  ")}) {
            reject(admin, suggestionId, body)
                    .andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.fields[0]").value("adminNote"));
        }
        performAs(user, get("/api/me/suggestions")).andExpect(jsonPath("$[0].status").value("pending"));

        reject(admin, suggestionId, Map.of("adminNote", "Katalogda var"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("rejected"))
                .andExpect(jsonPath("$.approvedTrimId", nullValue()));
        performAs(user, get("/api/me/suggestions")).andExpect(jsonPath("$[0].adminNote").value("Katalogda var"));
    }

    @Test
    @DisplayName("Yönetici listesi: varsayılan bekleyenler, eski önce; durum süzgeci ve sayfalama")
    void adminListFiltersAndPages() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();
        int first = (int) submit(user);
        int second = (int) submit(user);
        int third = (int) submit(user);
        reject(admin, first, Map.of("adminNote", "Not")).andExpect(status().isOk());

        performAs(admin, get("/api/admin/suggestions"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.size").value(20))
                .andExpect(jsonPath("$.content[*].id", contains(second, third)));
        performAs(admin, get("/api/admin/suggestions?status=rejected"))
                .andExpect(jsonPath("$.content[*].id", contains(first)));
        performAs(admin, get("/api/admin/suggestions?status=approved"))
                .andExpect(jsonPath("$.totalElements").value(0));
        performAs(admin, get("/api/admin/suggestions?status=all&size=2&page=1"))
                .andExpect(jsonPath("$.totalElements").value(3))
                .andExpect(jsonPath("$.content[*].id", contains(third)));
        for (String query : new String[]{"status=silinmis", "size=0", "size=101", "page=-1"}) {
            performAs(admin, get("/api/admin/suggestions?" + query))
                    .andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
        }
    }

    @Test
    @DisplayName("Olmayan öneri: onay ve ret 404")
    void unknownSuggestionIsNotFound() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");

        approve(admin, 999999, BRAND, "T10X").andExpect(status().isNotFound());
        reject(admin, 999999, Map.of("adminNote", "Not")).andExpect(status().isNotFound());
    }

    @Test
    @DisplayName("V12: hesap silinince önerinin submittedBy alanı null olur, öneri kalır")
    void v12DeletedAccountLeavesAnonymousSuggestion() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();
        long suggestionId = submit(user);
        performAs(admin, get("/api/admin/suggestions"))
                .andExpect(jsonPath("$.content[0].submittedBy.id").value(user.id()));

        performAs(user, withJson(delete("/api/me"), Map.of("password", PASSWORD))).andExpect(status().isNoContent());

        performAs(admin, get("/api/admin/suggestions"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.content[0].id").value(suggestionId))
                .andExpect(jsonPath("$.content[0].submittedBy", nullValue()));
        approve(admin, suggestionId, BRAND, "T10X")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.submittedBy", nullValue()));
    }

    private long submit(TestUser user) throws Exception {
        return json(performAs(user, withJson(post("/api/vehicles/suggestions"),
                Map.of("brandName", BRAND, "modelName", "T10X")))
                .andExpect(status().isCreated())).get("id").asLong();
    }

    private ResultActions approve(TestUser admin, long id, String brand, String model) throws Exception {
        return performAs(admin, withJson(put("/api/admin/suggestions/" + id + "/approve"),
                Map.of("brandName", brand, "brandCountry", "Türkiye", "modelName", model,
                        "trim", ELECTRIC_TRIM, "adminNote", "Eklendi")));
    }

    private ResultActions reject(TestUser admin, long id, Map<String, String> body) throws Exception {
        return performAs(admin, withJson(put("/api/admin/suggestions/" + id + "/reject"), body));
    }

    /** Test markasındaki donanım sayısı */
    private int trimCount() {
        return jdbcTemplate.queryForObject("""
                SELECT COUNT(*) FROM trims t JOIN models m ON m.id = t.model_id JOIN brands b ON b.id = m.brand_id
                WHERE b.name = ?
                """, Integer.class, BRAND);
    }
}
