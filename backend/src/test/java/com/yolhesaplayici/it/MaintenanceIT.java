package com.yolhesaplayici.it;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.test.web.servlet.ResultActions;

import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@ExtendWith(OutputCaptureExtension.class)
class MaintenanceIT extends AbstractIntegrationTest {

    private static final String CLEANUP = "/api/internal/maintenance/cleanup";
    private static final String HEADER = "X-Maintenance-Token";

    @Test
    @DisplayName("R7: süresi dolan rota, geçersiz token ve eski istatistik silinir; tekrar çağrıda 0")
    void r7CleanupDeletesOnlyExpiredRows() throws Exception {
        TestUser oneMonth = userWithRetention("1m");
        TestUser threeMonths = userWithRetention("3m");
        TestUser twelveMonths = userWithRetention("12m");
        TestUser unlimited = userWithRetention("unlimited");
        addRoute(oneMonth, "silinir-1m", "1 month 1 hour");
        addRoute(oneMonth, "kalir-1m", "20 days");
        addRoute(threeMonths, "silinir-3m", "3 months 1 hour");
        addRoute(threeMonths, "kalir-3m", "2 months");
        addRoute(twelveMonths, "silinir-12m", "12 months 1 hour");
        addRoute(twelveMonths, "kalir-12m", "11 months");
        addRoute(unlimited, "kalir-sinirsiz", "10 years");

        jdbcTemplate.update("DELETE FROM refresh_tokens");
        addToken(oneMonth, "suresi-dolmus", "-1 hour", null);
        addToken(oneMonth, "eski-iptal", "10 days", "31 days");
        addToken(oneMonth, "yeni-iptal", "10 days", "29 days");
        addToken(oneMonth, "gecerli", "10 days", null);

        jdbcTemplate.update("DELETE FROM route_calculations");
        addCalculation("12 months 1 hour");
        addCalculation("11 months");

        cleanup(MAINTENANCE_TOKEN).andExpect(status().isOk())
                .andExpect(jsonPath("$.deletedRoutes").value(3))
                .andExpect(jsonPath("$.deletedRefreshTokens").value(2))
                .andExpect(jsonPath("$.deletedCalculations").value(1))
                .andExpect(jsonPath("$.ranAt").isNotEmpty());

        assertEquals(List.of("kalir-12m", "kalir-1m", "kalir-3m", "kalir-sinirsiz"),
                jdbcTemplate.queryForList("SELECT name FROM saved_routes ORDER BY name COLLATE \"C\"", String.class));
        assertEquals(List.of("gecerli", "yeni-iptal"),
                jdbcTemplate.queryForList("SELECT token_hash FROM refresh_tokens ORDER BY token_hash", String.class));
        assertEquals(1, jdbcTemplate.queryForObject("SELECT COUNT(*) FROM route_calculations", Integer.class));

        cleanup(MAINTENANCE_TOKEN).andExpect(status().isOk())
                .andExpect(jsonPath("$.deletedRoutes").value(0))
                .andExpect(jsonPath("$.deletedRefreshTokens").value(0))
                .andExpect(jsonPath("$.deletedCalculations").value(0));
    }

    @Test
    @DisplayName("R8 / T22: tokensız ve yanlış token 401, doğru token 200; token loglanmaz")
    void r8TokenIsRequired(CapturedOutput output) throws Exception {
        expectUnauthorized(mockMvc.perform(post(CLEANUP)));
        expectUnauthorized(cleanup("yanlis"));
        expectUnauthorized(cleanup(""));
        cleanup(MAINTENANCE_TOKEN).andExpect(status().isOk());
        assertFalse(output.getAll().contains(MAINTENANCE_TOKEN));
    }

    @Test
    @DisplayName("R8 / T22: kullanıcı token'ı bakım yolunu açmaz, bakım token'ı başka yolu açmaz")
    void r8TokensAreNotInterchangeable() throws Exception {
        TestUser admin = createUserWithRole("SUPER_ADMIN");

        expectUnauthorized(performAs(admin, post(CLEANUP)));
        expectUnauthorized(performAs(admin, post(CLEANUP).header(HEADER, admin.accessToken())));
        expectUnauthorized(mockMvc.perform(get("/api/me").header(HEADER, MAINTENANCE_TOKEN)));
        expectUnauthorized(mockMvc.perform(get("/api/admin/users").header(HEADER, MAINTENANCE_TOKEN)));
    }

    private ResultActions cleanup(String token) throws Exception {
        return mockMvc.perform(post(CLEANUP).header(HEADER, token));
    }

    private static void expectUnauthorized(ResultActions result) throws Exception {
        result.andExpect(status().isUnauthorized()).andExpect(jsonPath("$.error").value("UNAUTHORIZED"));
    }

    private TestUser userWithRetention(String retention) throws Exception {
        TestUser user = register();
        performAs(user, withJson(put("/api/me/settings"), Map.of("routeRetention", retention)))
                .andExpect(status().isOk());
        return user;
    }

    /** @param age son kullanımdan bu yana geçen süre (PostgreSQL INTERVAL) */
    private void addRoute(TestUser user, String name, String age) {
        jdbcTemplate.update("""
                INSERT INTO saved_routes (user_id, name, origin_label, origin_lat, origin_lng,
                                          destination_label, destination_lat, destination_lng, last_used_at)
                VALUES (?, ?, 'A', 41, 29, 'B', 40, 32, LOCALTIMESTAMP - CAST(? AS INTERVAL))""",
                user.id(), name, age);
    }

    private void addToken(TestUser user, String hash, String expiresIn, String revokedAge) {
        jdbcTemplate.update("""
                INSERT INTO refresh_tokens (user_id, token_hash, expires_at, revoked_at)
                VALUES (?, ?, LOCALTIMESTAMP + CAST(? AS INTERVAL), LOCALTIMESTAMP - CAST(? AS INTERVAL))""",
                user.id(), hash, expiresIn, revokedAge);
    }

    private void addCalculation(String age) {
        jdbcTemplate.update("""
                INSERT INTO route_calculations (distance_km, fuel_cost_tl, total_cost_tl, created_at)
                VALUES (100, 200, 200, LOCALTIMESTAMP - CAST(? AS INTERVAL))""", age);
    }
}
