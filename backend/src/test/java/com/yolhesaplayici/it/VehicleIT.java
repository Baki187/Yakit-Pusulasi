package com.yolhesaplayici.it;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.everyItem;
import static org.hamcrest.Matchers.is;
import static org.hamcrest.Matchers.nullValue;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class VehicleIT extends AbstractIntegrationTest {

    @Test
    @DisplayName("V1: misafir kataloğu okur; marka ve model ada, donanım yıla (azalan) ve ada göre sıralı")
    void v1GuestReadsSortedCatalog() throws Exception {
        assertEquals(jdbcTemplate.queryForList("SELECT name FROM brands ORDER BY name", String.class),
                values(getOk("/api/vehicles/brands"), "name"));

        Long brandId = idOf("SELECT id FROM brands WHERE name = 'Volkswagen'");
        assertEquals(List.of("Golf", "Passat", "Polo"),
                values(getOk("/api/vehicles/brands/" + brandId + "/models"), "name"));

        Long modelId = idOf("SELECT id FROM models WHERE name = 'Golf' AND brand_id = " + brandId);
        JsonNode trims = getOk("/api/vehicles/models/" + modelId + "/trims");
        assertEquals(List.of("Golf 1.5 TSI Life", "Golf 2.0 TDI Life", "Golf GTE (PHEV)"), values(trims, "trimName"));
        assertEquals(List.of("2023", "2023", "2022"), values(trims, "year"));

        JsonNode phev = getOk("/api/vehicles/trims/" + trims.at("/2/id").asLong());
        assertEquals(28, phev.get("co2GKm").asInt());
        assertEquals("user", phev.get("dataSource").asText());
        assertTrue(phev.get("verified").asBoolean());
    }

    @ParameterizedTest
    @ValueSource(strings = {"/api/vehicles/brands/999999/models", "/api/vehicles/models/999999/trims",
            "/api/vehicles/trims/999999"})
    @DisplayName("V1: olmayan marka, model ve donanım 404")
    void v1UnknownCatalogRecordIsNotFound(String path) throws Exception {
        mockMvc.perform(get(path))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"));
    }

    @Test
    @DisplayName("V1: arama marka, model ve donanım adında harf duyarsız çalışır; en çok 20 sonuç")
    void v1SearchMatchesBrandModelAndTrimNames() throws Exception {
        search("volksWAGEN").andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(7))
                .andExpect(jsonPath("$[*].brandName", everyItem(is("Volkswagen"))));
        search("coRoLLa").andExpect(jsonPath("$.length()").value(2))
                .andExpect(jsonPath("$[*].modelName", everyItem(is("Corolla"))));
        search(" gte ").andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].trimId").isNumber())
                .andExpect(jsonPath("$[0].brandName").value("Volkswagen"))
                .andExpect(jsonPath("$[0].modelName").value("Golf"))
                .andExpect(jsonPath("$[0].trimName").value("Golf GTE (PHEV)"))
                .andExpect(jsonPath("$[0].year").value(2022))
                .andExpect(jsonPath("$[0].engineFuelType").value("phev"));

        search("1.").andExpect(jsonPath("$.length()").value(20)); // 20'den fazla donanım eşleşir
        search("%%").andExpect(status().isOk()).andExpect(jsonPath("$.length()").value(0));
        search("__").andExpect(jsonPath("$.length()").value(0));
    }

    @Test
    @DisplayName("V1: arama metni 2-100 karakter değilse 400")
    void v1SearchRejectsInvalidQuery() throws Exception {
        for (String q : List.of("", "a", " a ", "a".repeat(101))) {
            search(q).andExpect(status().isBadRequest()).andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
        }
        mockMvc.perform(get("/api/vehicles/search")).andExpect(status().isBadRequest());
        search("ab").andExpect(status().isOk());
        search("a".repeat(100)).andExpect(status().isOk());
    }

    @Test
    @DisplayName("V2: dizel araca benzin seçilemez (400), eklemede ve güncellemede")
    void v2IncompatibleFuelIsRejected() throws Exception {
        TestUser user = register();

        expectInvalid(add(user, Map.of("trimId", anyTrimId("diesel"), "activeFuelType", "petrol")));
        assertEquals(0, countRows("user_vehicles", "user_id", user.id()));

        long vehicleId = addVehicle(user);
        expectInvalid(update(user, vehicleId, Map.of("activeFuelType", "petrol")));
    }

    @Test
    @DisplayName("V3: 6. araç 409 MAX_VEHICLE_LIMIT_REACHED")
    void v3SixthVehicleIsRejected() throws Exception {
        TestUser user = register();
        for (int i = 0; i < 5; i++) {
            addVehicle(user);
        }

        add(user, Map.of("trimId", anyTrimId("diesel"), "activeFuelType", "diesel"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("MAX_VEHICLE_LIMIT_REACHED"));
        assertEquals(5, countRows("user_vehicles", "user_id", user.id()));
    }

    @Test
    @DisplayName("V4: yüzde, doğrudan değer ve fabrika değeri arasında geçişte etkin tüketim doğru")
    void v4EffectiveConsumptionFollowsMode() throws Exception {
        TestUser user = register();
        // Clio 1.0 TCe Joy: fabrika 6.80 / 4.90
        Long trimId = idOf("SELECT id FROM trims WHERE trim_name = 'Clio 1.0 TCe Joy'");

        JsonNode added = json(add(user, Map.of("trimId", trimId, "activeFuelType", "lpg",
                "consumptionAdjustmentPercent", 10)).andExpect(status().isCreated()));
        assertEffective("7.48", "5.39", added);
        assertEquals("Renault", added.at("/trim/brandName").asText());
        assertEquals("Clio", added.at("/trim/modelName").asText());
        assertEquals(116, added.at("/trim/co2GKm").asInt());
        assertFalse(added.has("userId"));
        long id = added.get("id").asLong();

        JsonNode custom = json(update(user, id, Map.of("activeFuelType", "petrol",
                "customConsumptionCityL100km", new BigDecimal("8.255"))).andExpect(status().isOk()));
        assertEffective("8.26", "4.90", custom); // otoyol fabrika değeri
        assertTrue(custom.get("consumptionAdjustmentPercent").isNull());

        assertEffective("6.80", "4.90",
                json(update(user, id, Map.of("activeFuelType", "petrol")).andExpect(status().isOk())));
        performAs(user, get("/api/me/vehicles"))
                .andExpect(jsonPath("$[0].activeFuelType").value("petrol"))
                .andExpect(jsonPath("$[0].customConsumptionCityL100km", nullValue()));
    }

    @Test
    @DisplayName("V4: yüzde ile doğrudan değer birlikte 400")
    void v4BothModesTogetherAreRejected() throws Exception {
        TestUser user = register();
        long vehicleId = addVehicle(user);
        Map<String, Object> both = Map.of("trimId", anyTrimId("diesel"), "activeFuelType", "diesel",
                "consumptionAdjustmentPercent", 10, "customConsumptionHighwayL100km", 5);

        expectInvalid(add(user, both));
        expectInvalid(update(user, vehicleId, both));
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "\"consumptionAdjustmentPercent\":-50.01", "\"consumptionAdjustmentPercent\":100.01",
            "\"customConsumptionCityL100km\":0", "\"customConsumptionCityL100km\":0.004",
            "\"customConsumptionHighwayL100km\":60.01", "\"customConsumptionHighwayL100km\":1e999999",
            "\"customFuelPrice\":0", "\"customFuelPrice\":1000.01"})
    @DisplayName("V4: sınır dışı sayısal alan 400, hatalı alanın adı döner")
    void v4ValuesOutsideLimitsAreRejected(String field) throws Exception {
        TestUser user = register();

        performAs(user, post("/api/me/vehicles").contentType(MediaType.APPLICATION_JSON)
                .content("{\"trimId\":" + anyTrimId("diesel") + ",\"activeFuelType\":\"diesel\"," + field + "}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.fields[0]").value(field.split("\"")[1]));
    }

    @Test
    @DisplayName("V5: ana araç silinince en eski kalan araç ana olur")
    void v5OldestVehicleBecomesPrimary() throws Exception {
        TestUser user = register();
        long first = addVehicle(user);
        long second = addVehicle(user);
        long third = addVehicle(user);
        performAs(user, patch("/api/me/vehicles/" + third + "/primary"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isPrimary").value(true));
        assertVehicles(user, third, first, second); // ana araç önce, sonra eklenme sırası

        deleteVehicle(user, third);
        assertVehicles(user, first, second);

        deleteVehicle(user, second); // ana olmayan araç silinince ana araç değişmez
        assertVehicles(user, first);

        deleteVehicle(user, first);
        assertVehicles(user);
    }

    /** Listede yalnızca bu araçlar, bu sırayla bulunur ve yalnızca ilki ana araçtır. */
    private void assertVehicles(TestUser user, Long... expectedIds) throws Exception {
        JsonNode vehicles = json(performAs(user, get("/api/me/vehicles")).andExpect(status().isOk()));
        List<Long> ids = new ArrayList<>();
        for (JsonNode vehicle : vehicles) {
            assertEquals(ids.isEmpty(), vehicle.get("isPrimary").asBoolean());
            ids.add(vehicle.get("id").asLong());
        }
        assertEquals(List.of(expectedIds), ids);
    }

    private void deleteVehicle(TestUser user, long id) throws Exception {
        performAs(user, delete("/api/me/vehicles/" + id)).andExpect(status().isNoContent());
    }

    private static void assertEffective(String city, String highway, JsonNode vehicle) {
        assertEquals(0, new BigDecimal(city).compareTo(vehicle.get("effectiveConsumptionCityL100km").decimalValue()),
                vehicle.toString());
        assertEquals(0,
                new BigDecimal(highway).compareTo(vehicle.get("effectiveConsumptionHighwayL100km").decimalValue()),
                vehicle.toString());
    }

    private static void expectInvalid(ResultActions result) throws Exception {
        result.andExpect(status().isBadRequest()).andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
    }

    private ResultActions add(TestUser user, Map<String, Object> body) throws Exception {
        return performAs(user, withJson(post("/api/me/vehicles"), new HashMap<>(body)));
    }

    private ResultActions update(TestUser user, long id, Map<String, Object> body) throws Exception {
        return performAs(user, withJson(put("/api/me/vehicles/" + id), body));
    }

    private ResultActions search(String q) throws Exception {
        return mockMvc.perform(get("/api/vehicles/search").param("q", q));
    }

    private JsonNode getOk(String path) throws Exception {
        return json(mockMvc.perform(get(path)).andExpect(status().isOk()));
    }

    private Long idOf(String sql) {
        return jdbcTemplate.queryForObject(sql, Long.class);
    }

    private static List<String> values(JsonNode array, String field) {
        List<String> values = new ArrayList<>();
        array.forEach(node -> values.add(node.get(field).asText()));
        return values;
    }
}
