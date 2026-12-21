package com.yolhesaplayici.it;

import com.fasterxml.jackson.databind.JsonNode;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.MethodSource;
import org.junit.jupiter.params.provider.ValueSource;
import org.slf4j.LoggerFactory;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.http.HttpHeaders;

import java.net.URI;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@ExtendWith(OutputCaptureExtension.class)
class AuthFlowIT extends AbstractIntegrationTest {

    @Test
    @DisplayName("T1: geçerli kayıt 201 döner, rol USER, parola özetlenerek saklanır")
    void t1RegisterCreatesUser() throws Exception {
        String email = uniqueEmail();

        JsonNode body = json(postJson("/api/auth/register",
                Map.of("email", email, "password", PASSWORD, "displayName", "Ali"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.user.role").value("USER"))
                .andExpect(jsonPath("$.accessToken").isNotEmpty())
                .andExpect(jsonPath("$.refreshToken").isNotEmpty()));

        String hash = jdbcTemplate.queryForObject(
                "SELECT password_hash FROM users WHERE id = ?", String.class, body.at("/user/id").asLong());
        assertNotEquals(PASSWORD, hash);
        assertTrue(hash.startsWith("$2a$10$"));
    }

    @Test
    @DisplayName("T2: aynı e-posta farklı harf büyüklüğüyle 409 EMAIL_ALREADY_EXISTS")
    void t2DuplicateEmailIsRejected() throws Exception {
        TestUser user = register();

        postJson("/api/auth/register", Map.of("email", user.email().toUpperCase(Locale.ROOT),
                "password", PASSWORD, "displayName", "Ali"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("EMAIL_ALREADY_EXISTS"));
    }

    static List<String> weakPasswords() {
        return List.of("abcdef1", "rakamsizparola", "ş".repeat(36) + "1"); // 7 karakter, rakamsız, 73 bayt
    }

    @ParameterizedTest
    @MethodSource("weakPasswords")
    @DisplayName("T3: zayıf parola 400 INVALID_REQUEST")
    void t3WeakPasswordIsRejected(String password) throws Exception {
        postJson("/api/auth/register",
                Map.of("email", uniqueEmail(), "password", password, "displayName", "Ali"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
    }

    @Test
    @DisplayName("T4: doğru giriş 200; yanlış parola ve olmayan e-posta aynı 401")
    void t4LoginDoesNotRevealWhichPartIsWrong() throws Exception {
        TestUser user = register();

        login(user.email(), PASSWORD)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.user.id").value(user.id()));
        JsonNode wrongPassword = json(login(user.email(), WRONG_PASSWORD)
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("INVALID_CREDENTIALS")));
        JsonNode unknownEmail = json(login(uniqueEmail(), PASSWORD)
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("INVALID_CREDENTIALS")));

        assertEquals(wrongPassword.get("message"), unknownEmail.get("message"));
    }

    @Test
    @DisplayName("T5: 5 yanlış girişten sonra doğru parola 429")
    void t5LoginLocksAfterFiveFailures() throws Exception {
        TestUser user = register();
        for (int i = 0; i < 5; i++) {
            login(user.email(), WRONG_PASSWORD).andExpect(status().isUnauthorized());
        }

        login(user.email(), PASSWORD)
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.error").value("TOO_MANY_REQUESTS"));
    }

    @Test
    @DisplayName("T7: süresi dolmuş erişim token'ı 401 TOKEN_EXPIRED")
    void t7ExpiredAccessToken() throws Exception {
        TestUser user = register();

        mockMvc.perform(get("/api/me").header(HttpHeaders.AUTHORIZATION, bearer(expiredAccessToken(user.id()))))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("TOKEN_EXPIRED"));
    }

    @Test
    @DisplayName("T8: refresh yeni çift verir; eski token'ın tekrarı 401 ve tüm token'lar iptal")
    void t8RefreshRotatesAndDetectsReuse() throws Exception {
        TestUser user = register();

        String rotated = json(refresh(user.refreshToken()).andExpect(status().isOk())).get("refreshToken").asText();
        assertNotEquals(user.refreshToken(), rotated);

        refresh(user.refreshToken())
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("REFRESH_TOKEN_INVALID"));
        refresh(rotated)
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("REFRESH_TOKEN_INVALID"));
        assertEquals(0L, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM refresh_tokens WHERE user_id = ? AND revoked_at IS NULL",
                Long.class, user.id()));
    }

    @Test
    @DisplayName("T9: logout sonrası aynı refresh token 401")
    void t9LogoutRevokesRefreshToken() throws Exception {
        TestUser user = register();

        postJson("/api/auth/logout", Map.of("refreshToken", user.refreshToken())).andExpect(status().isNoContent());

        refresh(user.refreshToken())
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("REFRESH_TOKEN_INVALID"));
    }

    @ParameterizedTest
    @ValueSource(strings = {"/api/me", "/api/me/vehicles", "/api/admin/users", "/api/admin/suggestions"})
    @DisplayName("T10: token'sız korumalı uç 401")
    void t10ProtectedEndpointsRequireToken(String path) throws Exception {
        mockMvc.perform(get(path))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("UNAUTHORIZED"));
    }

    @ParameterizedTest
    @ValueSource(strings = {"/api/me", "/api/me/vehicles", "/api/admin/users"})
    @DisplayName("T19: eski X-Admin-Key ve X-User-ID başlıkları etkisiz")
    void t19LegacyHeadersAreIgnored(String path) throws Exception {
        TestUser user = register();

        mockMvc.perform(get(path).header("X-Admin-Key", "herhangi-bir-deger").header("X-User-ID", user.id()))
                .andExpect(status().isUnauthorized());
    }

    @ParameterizedTest
    @ValueSource(strings = {"/api/%61dmin/users", "/api//admin/users", "/api/admin/users/",
            "/api/admin;x=1/users", "/API/ADMIN/users"})
    @DisplayName("T20: yol atlatma biçimleri token'sız ve USER token'ıyla 200 dönmez")
    void t20PathTricksDoNotBypassSecurity(String path) throws Exception {
        TestUser user = register();
        URI uri = URI.create(path); // şablon olarak verilseydi % işareti yeniden kodlanırdı

        int asGuest = mockMvc.perform(get(uri)).andReturn().getResponse().getStatus();
        int asUser = performAs(user, get(uri)).andReturn().getResponse().getStatus();

        assertTrue(List.of(400, 401, 403, 404).contains(asGuest), "misafir: " + asGuest);
        assertTrue(List.of(400, 401, 403, 404).contains(asUser), "USER: " + asUser);
    }

    @Test
    @DisplayName("T21: yanıtlarda ve loglarda parola veya token izi yok")
    void t21SecretsAreNotLoggedOrEchoed(CapturedOutput output) throws Exception {
        String email = uniqueEmail();
        String newPassword = "yeniParola2";
        List<String> tokens = new ArrayList<>();
        List<String> responses = new ArrayList<>();

        JsonNode registered = json(postJson("/api/auth/register",
                Map.of("email", email, "password", PASSWORD, "displayName", "Ali")).andExpect(status().isCreated()));
        collect(registered, tokens, responses);
        JsonNode loggedIn = json(login(email, PASSWORD).andExpect(status().isOk()));
        collect(loggedIn, tokens, responses);
        responses.add(json(login(email, WRONG_PASSWORD).andExpect(status().isUnauthorized())).toString());
        JsonNode refreshed = json(refresh(loggedIn.get("refreshToken").asText()).andExpect(status().isOk()));
        collect(refreshed, tokens, responses);
        JsonNode changed = json(mockMvc.perform(withJson(put("/api/me/password"),
                        Map.of("currentPassword", PASSWORD, "newPassword", newPassword))
                        .header(HttpHeaders.AUTHORIZATION, bearer(refreshed.get("accessToken").asText())))
                .andExpect(status().isOk()));
        collect(changed, tokens, responses);

        // Yakalamanın gerçekten çalıştığını kanıtlar; yoksa aşağıdaki denetimler boşuna geçerdi
        LoggerFactory.getLogger(AuthFlowIT.class).info("yakalama-denetimi");
        assertTrue(output.getAll().contains("yakalama-denetimi"));

        assertEquals(8, tokens.size());
        for (String token : tokens) {
            assertFalse(output.getAll().contains(token), "Logda token var");
        }
        for (String password : List.of(PASSWORD, WRONG_PASSWORD, newPassword)) {
            assertFalse(output.getAll().contains(password), "Logda parola var");
            assertTrue(responses.stream().noneMatch(body -> body.contains(password)), "Yanıtta parola var");
        }
        assertTrue(responses.stream().noneMatch(body -> body.contains("$2a$")), "Yanıtta parola özeti var");
    }

    private static void collect(JsonNode body, List<String> tokens, List<String> responses) {
        tokens.add(body.get("accessToken").asText());
        tokens.add(body.get("refreshToken").asText());
        responses.add(body.toString());
    }
}
