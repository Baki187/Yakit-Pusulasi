package com.yolhesaplayici.it;

import com.yolhesaplayici.dto.RouteCostResponse;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.Map;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class GuestAccessIT extends AbstractIntegrationTest {

    @Test
    @DisplayName("T18: misafir kataloğu okur")
    void t18GuestReadsCatalog() throws Exception {
        mockMvc.perform(get("/api/vehicles/brands"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].name").isNotEmpty());
    }

    @Test
    @DisplayName("T18: misafir hesaplama yapar")
    void t18GuestCalculatesRouteCost() throws Exception {
        when(calculationEngineService.calculateRouteCost(any())).thenReturn(RouteCostResponse.builder().build());

        postJson("/api/calculate/route-cost", Map.of(
                "origin", Map.of("lat", 41.0, "lon", 29.0),
                "destination", Map.of("lat", 39.9, "lon", 32.8),
                "trimId", 1, "activeFuelType", "diesel"))
                .andExpect(status().isOk());
    }

    @Test
    @DisplayName("T18: misafir araç listeleyemez ve ekleyemez (401)")
    void t18GuestCannotManageVehicles() throws Exception {
        mockMvc.perform(get("/api/me/vehicles")).andExpect(status().isUnauthorized());
        postJson("/api/me/vehicles", Map.of("trimId", 1, "activeFuelType", "diesel"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("UNAUTHORIZED"));
    }
}
