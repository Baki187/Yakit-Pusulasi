package com.yolhesaplayici.it;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.Map;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class OwnershipIT extends AbstractIntegrationTest {

    @Test
    @DisplayName("T13: kullanıcı başkasının aracını değiştiremez ve silemez (404)")
    void t13OthersVehicleIsNotFound() throws Exception {
        TestUser userA = register();
        TestUser userB = register();
        long vehicleOfB = addVehicle(userB);

        performAs(userA, withJson(put("/api/me/vehicles/" + vehicleOfB),
                Map.of("trimId", anyTrimId("diesel"), "activeFuelType", "diesel", "nickname", "Ele geçirildi")))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"));
        performAs(userA, patch("/api/me/vehicles/" + vehicleOfB + "/primary")).andExpect(status().isNotFound());
        performAs(userA, delete("/api/me/vehicles/" + vehicleOfB)).andExpect(status().isNotFound());

        performAs(userB, get("/api/me/vehicles"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].id").value(vehicleOfB))
                .andExpect(jsonPath("$[0].nickname").value("Araç"));
    }

    @Test
    @DisplayName("T13: araç listesi yalnızca kendi araçlarını içerir")
    void t13ListContainsOnlyOwnVehicles() throws Exception {
        TestUser userA = register();
        TestUser userB = register();
        addVehicle(userA);

        performAs(userB, get("/api/me/vehicles"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(0));
    }
}
