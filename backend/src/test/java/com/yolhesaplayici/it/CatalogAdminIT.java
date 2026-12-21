package com.yolhesaplayici.it;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.util.List;
import java.util.Locale;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class CatalogAdminIT extends AbstractIntegrationTest {

    private static final String CATALOG = "/api/admin/catalog";
    private static final String BRAND = TEST_BRAND_PREFIX + "Marka";
    private static final Map<String, Object> PETROL_TRIM = Map.of("trimName", "1.0", "year", 2024,
            "engineFuelType", "petrol", "consumptionCityL100km", 7.255, "consumptionHighwayL100km", 5);

    @Test
    @DisplayName("Marka, model ve donanım eklenir, güncellenir, silinir")
    void catalogCrud() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        long brandId = createBrand(admin, " " + BRAND + " ");
        long modelId = createModel(admin, brandId, "Model");
        performAs(admin, withJson(post(CATALOG + "/models/" + modelId + "/trims"), PETROL_TRIM))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.consumptionCityL100km").value(7.26))
                .andExpect(jsonPath("$.dataSource").value("manual"))
                .andExpect(jsonPath("$.verified").value(true));

        performAs(admin, withJson(put(CATALOG + "/brands/" + brandId), Map.of("name", BRAND, "country", "Türkiye")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value(BRAND))
                .andExpect(jsonPath("$.country").value("Türkiye"));
        performAs(admin, withJson(put(CATALOG + "/models/" + modelId),
                Map.of("name", "MODEL", "startYear", 2020, "endYear", 2024)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("MODEL"))
                .andExpect(jsonPath("$.endYear").value(2024));
        long trimId = json(mockMvc.perform(get("/api/vehicles/models/" + modelId + "/trims"))).at("/0/id").asLong();
        performAs(admin, withJson(put(CATALOG + "/trims/" + trimId), Map.of("engineFuelType", "diesel",
                "consumptionCityL100km", 5, "consumptionHighwayL100km", 4)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.engineFuelType").value("diesel"))
                .andExpect(jsonPath("$.trimName").isEmpty());

        performAs(admin, delete(CATALOG + "/trims/" + trimId)).andExpect(status().isNoContent());
        mockMvc.perform(get("/api/vehicles/trims/" + trimId)).andExpect(status().isNotFound());
        createTrim(admin, modelId);
        performAs(admin, delete(CATALOG + "/models/" + modelId)).andExpect(status().isNoContent()); // donanımıyla
        createTrim(admin, createModel(admin, brandId, "Model"));
        performAs(admin, delete(CATALOG + "/brands/" + brandId)).andExpect(status().isNoContent()); // modelleriyle
        assertEquals(0, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM models WHERE brand_id = ?", Integer.class, brandId));
    }

    @Test
    @DisplayName("Geçersiz donanım verisi ve model yılı 400; olmayan kayıt 404")
    void invalidDataAndUnknownRecords() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        long brandId = createBrand(admin, BRAND);
        long modelId = createModel(admin, brandId, "Model");

        performAs(admin, withJson(post(CATALOG + "/models/" + modelId + "/trims"), Map.of("engineFuelType", "phev")))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
        performAs(admin, withJson(put(CATALOG + "/models/" + modelId),
                Map.of("name", "Model", "startYear", 2024, "endYear", 2020)))
                .andExpect(status().isBadRequest());

        for (MockHttpServletRequestBuilder request : List.of(
                withJson(put(CATALOG + "/brands/999999"), Map.of("name", BRAND + "2")),
                withJson(post(CATALOG + "/brands/999999/models"), Map.of("name", "Model")),
                withJson(put(CATALOG + "/models/999999"), Map.of("name", "Model")),
                withJson(post(CATALOG + "/models/999999/trims"), PETROL_TRIM),
                withJson(put(CATALOG + "/trims/999999"), PETROL_TRIM),
                delete(CATALOG + "/brands/999999"), delete(CATALOG + "/models/999999"),
                delete(CATALOG + "/trims/999999"))) {
            performAs(admin, request).andExpect(status().isNotFound());
        }
    }

    @Test
    @DisplayName("V9: aynı ad (farklı harf, boşluk) markada ve aynı markanın modelinde 409")
    void v9DuplicateNamesAreRejected() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        long brandId = createBrand(admin, BRAND);
        long otherBrandId = createBrand(admin, BRAND + "2");
        long modelId = createModel(admin, brandId, "Model");
        long otherModelId = createModel(admin, brandId, "Model 2");
        createModel(admin, otherBrandId, "Model"); // başka markada aynı ad serbest

        expectConflict("CATALOG_DUPLICATE",
                performAs(admin, withJson(post(CATALOG + "/brands"), Map.of("name", " " + BRAND.toLowerCase(Locale.ROOT) + " "))));
        expectConflict("CATALOG_DUPLICATE",
                performAs(admin, withJson(put(CATALOG + "/brands/" + otherBrandId), Map.of("name", BRAND.toUpperCase(Locale.ROOT)))));
        expectConflict("CATALOG_DUPLICATE",
                performAs(admin, withJson(post(CATALOG + "/brands/" + brandId + "/models"), Map.of("name", "mOdEl"))));
        expectConflict("CATALOG_DUPLICATE",
                performAs(admin, withJson(put(CATALOG + "/models/" + otherModelId), Map.of("name", "MODEL"))));

        // Kendi adının harflerini değiştirmek çakışma sayılmaz
        performAs(admin, withJson(put(CATALOG + "/models/" + modelId), Map.of("name", "MODEL")))
                .andExpect(status().isOk());
    }

    @Test
    @DisplayName("V10: kullanıcı aracındaki donanım, modeli ve markası silinemez, donanımın yakıt türü değişmez; araç silinince serbest")
    void v10CatalogInUseCannotBeDeleted() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();
        long brandId = createBrand(admin, BRAND);
        long modelId = createModel(admin, brandId, "Model");
        long trimId = createTrim(admin, modelId);
        long vehicleId = json(performAs(user, withJson(post("/api/me/vehicles"),
                Map.of("trimId", trimId, "activeFuelType", "lpg")))
                .andExpect(status().isCreated())).get("id").asLong();

        // Yakıt türü değişemez; aynı türle diğer alanlar güncellenebilir
        Map<String, Object> diesel = Map.of("engineFuelType", "diesel",
                "consumptionCityL100km", 5, "consumptionHighwayL100km", 4);
        expectConflict("CATALOG_IN_USE", performAs(admin, withJson(put(CATALOG + "/trims/" + trimId), diesel)));
        performAs(admin, withJson(put(CATALOG + "/trims/" + trimId), Map.of("trimName", "1.0 Yeni",
                "engineFuelType", "petrol", "consumptionCityL100km", 7, "consumptionHighwayL100km", 5)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.trimName").value("1.0 Yeni"));
        assertEquals("petrol", jdbcTemplate.queryForObject(
                "SELECT engine_fuel_type FROM trims WHERE id = ?", String.class, trimId));

        List<String> paths = List.of(CATALOG + "/trims/" + trimId, CATALOG + "/models/" + modelId,
                CATALOG + "/brands/" + brandId);
        for (String path : paths) {
            expectConflict("CATALOG_IN_USE", performAs(admin, delete(path)));
        }

        performAs(user, delete("/api/me/vehicles/" + vehicleId)).andExpect(status().isNoContent());
        performAs(admin, withJson(put(CATALOG + "/trims/" + trimId), diesel))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.engineFuelType").value("diesel"));
        for (String path : paths) {
            performAs(admin, delete(path)).andExpect(status().isNoContent());
        }
    }

    @Test
    @DisplayName("V11: USER katalog ve öneri yönetim uçlarında 403, misafir 401")
    void v11UserCannotManageCatalogOrSuggestions() throws Exception {
        TestUser user = register();
        long brandId = createBrand(createUserWithRole("ADMIN"), BRAND);

        List<MockHttpServletRequestBuilder> requests = List.of(
                withJson(post(CATALOG + "/brands"), Map.of("name", BRAND + "2")),
                withJson(put(CATALOG + "/brands/" + brandId), Map.of("name", BRAND + "2")),
                delete(CATALOG + "/brands/" + brandId),
                withJson(post(CATALOG + "/brands/" + brandId + "/models"), Map.of("name", "Model")),
                withJson(put(CATALOG + "/models/1"), Map.of("name", "Model")),
                delete(CATALOG + "/models/1"),
                withJson(post(CATALOG + "/models/1/trims"), PETROL_TRIM),
                withJson(put(CATALOG + "/trims/1"), PETROL_TRIM),
                delete(CATALOG + "/trims/1"),
                get("/api/admin/suggestions"),
                withJson(put("/api/admin/suggestions/1/approve"),
                        Map.of("brandName", BRAND, "modelName", "Model", "trim", PETROL_TRIM)),
                withJson(put("/api/admin/suggestions/1/reject"), Map.of("adminNote", "Not")));
        for (MockHttpServletRequestBuilder request : requests) {
            mockMvc.perform(request).andExpect(status().isUnauthorized());
            performAs(user, request)
                    .andExpect(status().isForbidden())
                    .andExpect(jsonPath("$.error").value("FORBIDDEN"));
        }
        assertEquals(1, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM brands WHERE name LIKE ?", Integer.class, BRAND + "%"));
    }

    private static void expectConflict(String code, ResultActions result) throws Exception {
        result.andExpect(status().isConflict()).andExpect(jsonPath("$.error").value(code));
    }

    private long createBrand(TestUser admin, String name) throws Exception {
        return create(admin, "/brands", Map.of("name", name));
    }

    private long createModel(TestUser admin, long brandId, String name) throws Exception {
        return create(admin, "/brands/" + brandId + "/models", Map.of("name", name));
    }

    private long createTrim(TestUser admin, long modelId) throws Exception {
        return create(admin, "/models/" + modelId + "/trims", PETROL_TRIM);
    }

    private long create(TestUser admin, String path, Object body) throws Exception {
        return json(performAs(admin, withJson(post(CATALOG + path), body)).andExpect(status().isCreated()))
                .get("id").asLong();
    }
}
