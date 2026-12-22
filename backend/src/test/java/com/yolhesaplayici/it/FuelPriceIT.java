package com.yolhesaplayici.it;

import com.yolhesaplayici.service.FuelPriceChangedEvent;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.contains;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class FuelPriceIT extends AbstractIntegrationTest {

    private static final String PRICES = "/api/fuel/prices";
    private static final String ADMIN_PRICES = "/api/admin/fuel/prices";

    @Test
    @DisplayName("F1: misafir dört fiyatı sabit sırayla ve birimiyle görür; geçersiz tür 404")
    void f1GuestReadsPrices() throws Exception {
        mockMvc.perform(get(PRICES))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[*].fuelType", contains("petrol", "diesel", "lpg", "electric")))
                .andExpect(jsonPath("$[*].unit", contains("L", "L", "L", "kWh")))
                .andExpect(jsonPath("$[0].priceTl").value(42.0))
                .andExpect(jsonPath("$[0].updatedAt").isNotEmpty())
                .andExpect(jsonPath("$[0].stale").value(false));
        mockMvc.perform(get(PRICES + "/electric"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.unit").value("kWh"));
        mockMvc.perform(get(PRICES + "/kerosene"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"));
    }

    @Test
    @DisplayName("F2: iki tür güncellenir, ikisinin tarihi yenilenir; olay yalnızca fiyatı değişen tür için")
    void f2AdminUpdatesAndConfirms() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        makeOld();

        update(admin, item("petrol", "55.125"), item("diesel", "41"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.prices[*].fuelType", contains("petrol", "diesel", "lpg", "electric")))
                .andExpect(jsonPath("$.prices[*].stale", contains(false, false, true, true)))
                .andExpect(jsonPath("$.prices[0].priceTl").value(55.125))
                .andExpect(jsonPath("$.prices[0].updatedBy.id").value(admin.id()))
                .andExpect(jsonPath("$.prices[0].updatedBy.displayName").value("Test Kullanıcısı"))
                .andExpect(jsonPath("$.prices[0].updatedBy.email").doesNotExist())
                .andExpect(jsonPath("$.prices[1].updatedBy.id").value(admin.id()))
                .andExpect(jsonPath("$.prices[2].updatedBy").isEmpty())
                .andExpect(jsonPath("$.autoSyncEnabled").value(false))
                .andExpect(jsonPath("$.maxAgeDays").value(7));

        List<FuelPriceChangedEvent> events = fuelPriceEvents.events();
        assertEquals(1, events.size());
        assertEquals("petrol", events.get(0).fuelType());
        assertEquals(new BigDecimal("42.000"), events.get(0).oldPrice());
        assertEquals(new BigDecimal("55.125"), events.get(0).newPrice());
        assertEquals(4, jdbcTemplate.queryForObject("SELECT COUNT(*) FROM fuel_prices", Integer.class));
    }

    @ParameterizedTest
    @ValueSource(strings = {
            "{\"items\":[{\"fuelType\":\"petrol\",\"priceTl\":50},{\"fuelType\":\"petrol\",\"priceTl\":51}]}",
            "{\"items\":[{\"fuelType\":\"petrol\",\"priceTl\":0}]}",
            "{\"items\":[{\"fuelType\":\"petrol\",\"priceTl\":50.1234}]}",
            "{\"items\":[{\"fuelType\":\"petrol\",\"priceTl\":1000.001}]}",
            "{\"items\":[{\"fuelType\":\"petrol\",\"priceTl\":1e999999999}]}",
            "{\"items\":[{\"fuelType\":\"kerosene\",\"priceTl\":50}]}",
            "{\"items\":[{\"fuelType\":\"petrol\"}]}",
            "{\"items\":[null]}", "{\"items\":[]}", "{}",
            "[{\"fuelType\":\"petrol\",\"priceTl\":50}]"})
    @DisplayName("F3: tekrar eden veya geçersiz tür, sınır dışı fiyat, boş liste ve düz dizi 400; fiyat değişmez")
    void f3InvalidUpdateIsRejected(String body) throws Exception {
        performAs(createUserWithRole("ADMIN"), put(ADMIN_PRICES).contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));

        assertEquals(0, new BigDecimal("42").compareTo(jdbcTemplate.queryForObject(
                "SELECT price_tl FROM fuel_prices WHERE fuel_type = 'petrol'", BigDecimal.class)));
        assertEquals(List.of(), fuelPriceEvents.events());
    }

    @Test
    @DisplayName("F4: USER yönetim uçlarında 403, misafir 401")
    void f4UserCannotManagePrices() throws Exception {
        TestUser user = register();
        for (MockHttpServletRequestBuilder request : List.of(get(ADMIN_PRICES),
                withJson(put(ADMIN_PRICES), Map.of("items", List.of(item("petrol", "50")))),
                post(ADMIN_PRICES + "/sync"))) {
            mockMvc.perform(request).andExpect(status().isUnauthorized());
            performAs(user, request)
                    .andExpect(status().isForbidden())
                    .andExpect(jsonPath("$.error").value("FORBIDDEN"));
        }
    }

    @Test
    @DisplayName("F5: anahtar yokken elle senkron 503; dışarı istek gitmez")
    void f5SyncWithoutKeyIsUnavailable() throws Exception {
        performAs(createUserWithRole("ADMIN"), post(ADMIN_PRICES + "/sync"))
                .andExpect(status().isServiceUnavailable())
                .andExpect(jsonPath("$.error").value("FUEL_SYNC_UNAVAILABLE"));
        assertEquals(List.of(), EXTERNAL.requests());
    }

    @Test
    @DisplayName("F6: eski fiyat stale; aynı fiyatla teyit bayrağı kaldırır, olay üretmez")
    void f6ConfirmingClearsStaleFlag() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        makeOld();
        mockMvc.perform(get(PRICES + "/petrol")).andExpect(jsonPath("$.stale").value(true));

        update(admin, item("petrol", "42")).andExpect(status().isOk());

        mockMvc.perform(get(PRICES + "/petrol")).andExpect(jsonPath("$.stale").value(false));
        assertEquals(List.of(), fuelPriceEvents.events());
    }

    @Test
    @DisplayName("F7: güncelleyen hesap silinince updatedBy null, fiyat kalır")
    void f7DeletedUpdaterBecomesNull() throws Exception {
        TestUser updater = createUserWithRole("ADMIN");
        update(updater, item("lpg", "25.5")).andExpect(status().isOk());

        performAs(updater, withJson(delete("/api/me"), Map.of("password", PASSWORD)))
                .andExpect(status().isNoContent());

        performAs(createUserWithRole("ADMIN"), get(ADMIN_PRICES))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.prices[2].priceTl").value(25.5))
                .andExpect(jsonPath("$.prices[2].updatedBy").isEmpty());
    }

    private void makeOld() {
        jdbcTemplate.update("UPDATE fuel_prices SET updated_at = NOW() - INTERVAL '8 days'");
    }

    private static Map<String, Object> item(String fuelType, String price) {
        return Map.of("fuelType", fuelType, "priceTl", new BigDecimal(price));
    }

    @SafeVarargs
    private ResultActions update(TestUser admin, Map<String, Object>... items) throws Exception {
        return performAs(admin, withJson(put(ADMIN_PRICES), Map.of("items", List.of(items))));
    }
}
