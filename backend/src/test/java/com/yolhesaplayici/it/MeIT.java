package com.yolhesaplayici.it;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.contains;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class MeIT extends AbstractIntegrationTest {

    private static final String NEW_PASSWORD = "yeniParola2";

    @Test
    @DisplayName("GET /api/me: rol USER ve alfabetik 8 yetki")
    void getMeReturnsProfileAndSortedPermissions() throws Exception {
        TestUser user = register();

        performAs(user, get("/api/me"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(user.id()))
                .andExpect(jsonPath("$.email").value(user.email()))
                .andExpect(jsonPath("$.preferredLanguage").value("tr"))
                .andExpect(jsonPath("$.routeRetention").value("unlimited"))
                .andExpect(jsonPath("$.role").value("USER"))
                .andExpect(jsonPath("$.permissions", contains("CALC_RUN", "CATALOG_READ", "FUEL_LOG_OWN_MANAGE",
                        "NOTIFICATION_OWN_READ", "PROFILE_OWN_MANAGE", "ROUTE_OWN_MANAGE", "SUGGESTION_CREATE",
                        "VEHICLE_OWN_MANAGE")));
    }

    @Test
    @DisplayName("PUT /api/me: görünen ad kırpılarak kaydedilir")
    void updateProfileTrimsDisplayName() throws Exception {
        TestUser user = register();

        performAs(user, withJson(put("/api/me"), Map.of("displayName", "  Yeni Ad  ")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.displayName").value("Yeni Ad"));

        performAs(user, get("/api/me")).andExpect(jsonPath("$.displayName").value("Yeni Ad"));
    }

    @ParameterizedTest
    @ValueSource(strings = {"", "   ", "  a  "})
    @DisplayName("PUT /api/me: boş veya kırpılınca kısa kalan ad 400")
    void updateProfileRejectsInvalidDisplayName(String displayName) throws Exception {
        performAs(register(), withJson(put("/api/me"), Map.of("displayName", displayName)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
    }

    @Test
    @DisplayName("Parola değiştirme: yanlış mevcut parola 400 ve fields")
    void changePasswordRejectsWrongCurrentPassword() throws Exception {
        TestUser user = register();

        changePassword(user, WRONG_PASSWORD, NEW_PASSWORD)
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"))
                .andExpect(jsonPath("$.fields", contains("currentPassword")));
        login(user.email(), PASSWORD).andExpect(status().isOk());
    }

    @Test
    @DisplayName("Parola değiştirme: yeni parola aynıysa veya zayıfsa 400")
    void changePasswordRejectsSameOrWeakPassword() throws Exception {
        TestUser user = register();

        changePassword(user, PASSWORD, PASSWORD)
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.message").value("Yeni parola mevcut paroladan farklı olmalıdır"));
        changePassword(user, PASSWORD, "rakamsizparola")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.fields", contains("newPassword")));
    }

    @Test
    @DisplayName("Parola değiştirme: yeni çift verilir, eski oturumlar ve eski parola geçersiz olur")
    void changePasswordClosesOtherSessions() throws Exception {
        TestUser user = register();

        JsonNode body = json(changePassword(user, PASSWORD, NEW_PASSWORD)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.user.id").value(user.id())));

        // Yeni çift önce denenir: eski token'ın tekrar kullanımı kullanıcının tüm token'larını iptal eder
        mockMvc.perform(get("/api/me")
                        .header(HttpHeaders.AUTHORIZATION, bearer(body.get("accessToken").asText())))
                .andExpect(status().isOk());
        refresh(body.get("refreshToken").asText()).andExpect(status().isOk());

        refresh(user.refreshToken())
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("REFRESH_TOKEN_INVALID"));
        login(user.email(), PASSWORD).andExpect(status().isUnauthorized());
        login(user.email(), NEW_PASSWORD).andExpect(status().isOk());
    }

    @Test
    @DisplayName("Yanlış mevcut parolayla 5 deneme sonra 429 (parola değiştirme, silme ve giriş)")
    void wrongCurrentPasswordCountsTowardsLoginLock() throws Exception {
        TestUser user = register();
        for (int i = 0; i < 5; i++) {
            changePassword(user, WRONG_PASSWORD, NEW_PASSWORD).andExpect(status().isBadRequest());
        }

        changePassword(user, PASSWORD, NEW_PASSWORD)
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.error").value("TOO_MANY_REQUESTS"));
        deleteAccount(user, PASSWORD).andExpect(status().isTooManyRequests());
        login(user.email(), PASSWORD).andExpect(status().isTooManyRequests());
    }

    @Test
    @DisplayName("Ayarlar: gönderilen alan değişir, gönderilmeyen kalır")
    void updateSettingsChangesOnlySentFields() throws Exception {
        TestUser user = register();

        performAs(user, withJson(put("/api/me/settings"), Map.of("preferredLanguage", "en")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.preferredLanguage").value("en"))
                .andExpect(jsonPath("$.routeRetention").value("unlimited"));
        performAs(user, withJson(put("/api/me/settings"), Map.of("routeRetention", "3m")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.preferredLanguage").value("en"))
                .andExpect(jsonPath("$.routeRetention").value("3m"));
    }

    @ParameterizedTest
    @ValueSource(strings = {"{\"preferredLanguage\":\"de\"}", "{\"routeRetention\":\"2m\"}", "{}"})
    @DisplayName("Ayarlar: geçersiz değer veya boş gövde 400")
    void updateSettingsRejectsInvalidBody(String body) throws Exception {
        performAs(register(), put("/api/me/settings").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
    }

    @Test
    @DisplayName("T17: hesap silme yanlış parolayla 400, hesap kalır")
    void t17DeleteAccountRequiresPassword() throws Exception {
        TestUser user = register();

        deleteAccount(user, WRONG_PASSWORD)
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.fields", contains("password")));
        assertEquals(1, countRows("users", "id", user.id()));
    }

    @Test
    @DisplayName("T17: hesap silinince kullanıcı verisi kalmaz, öneri anonimleşir, token'lar geçersiz")
    void t17DeleteAccountRemovesAllUserData() throws Exception {
        TestUser user = register();
        TestUser other = register();
        addVehicle(user);
        addVehicle(other);
        long suggestionId = json(performAs(user, withJson(post("/api/vehicles/suggestions"),
                Map.of("brandName", "Marka", "modelName", "Model", "year", 2020)))
                .andExpect(status().isCreated())).get("id").asLong();
        assertEquals(user.id(), suggestionOwner(suggestionId));

        deleteAccount(user, PASSWORD).andExpect(status().isNoContent());

        assertEquals(0, countRows("users", "id", user.id()));
        for (String table : List.of("user_roles", "refresh_tokens", "user_vehicles")) {
            assertEquals(0, countRows(table, "user_id", user.id()), table);
            assertEquals(1, countRows(table, "user_id", other.id()), table); // başkasının verisi durur
        }
        assertNull(suggestionOwner(suggestionId));
        performAs(user, get("/api/me")).andExpect(status().isUnauthorized());
        refresh(user.refreshToken())
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("REFRESH_TOKEN_INVALID"));
    }

    private Long suggestionOwner(long suggestionId) {
        return jdbcTemplate.queryForObject(
                "SELECT user_id FROM vehicle_suggestions WHERE id = ?", Long.class, suggestionId);
    }

    private ResultActions changePassword(TestUser user, String current, String next) throws Exception {
        return performAs(user, withJson(put("/api/me/password"),
                Map.of("currentPassword", current, "newPassword", next)));
    }

    private ResultActions deleteAccount(TestUser user, String password) throws Exception {
        return performAs(user, withJson(delete("/api/me"), Map.of("password", password)));
    }
}
