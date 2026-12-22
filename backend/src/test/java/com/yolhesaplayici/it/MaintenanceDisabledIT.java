package com.yolhesaplayici.it;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Ayrı Spring bağlamı: {@code MAINTENANCE_TOKEN} tanımsız uygulama */
@TestPropertySource(properties = "app.maintenance-token=")
class MaintenanceDisabledIT extends AbstractIntegrationTest {

    @Test
    @DisplayName("R8: MAINTENANCE_TOKEN tanımsızsa her istek 401")
    void r8UndefinedTokenClosesEndpoint() throws Exception {
        for (String token : new String[]{MAINTENANCE_TOKEN, "", " "}) {
            mockMvc.perform(post("/api/internal/maintenance/cleanup").header("X-Maintenance-Token", token))
                    .andExpect(status().isUnauthorized())
                    .andExpect(jsonPath("$.error").value("UNAUTHORIZED"));
        }
    }
}
