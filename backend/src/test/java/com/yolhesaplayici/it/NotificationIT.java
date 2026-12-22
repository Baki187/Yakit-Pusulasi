package com.yolhesaplayici.it;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.contains;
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

@ExtendWith(OutputCaptureExtension.class)
class NotificationIT extends AbstractIntegrationTest {

    private static final String NOTIFICATIONS = "/api/me/notifications";
    private static final String PREFERENCES = "/api/me/notification-preferences";
    private static final String BRAND = TEST_BRAND_PREFIX + "Togg";

    @Test
    @DisplayName("N1: fiyat değişince yalnızca o yakıtı kullanana, araç sayısından bağımsız tek bildirim")
    void n1FuelPriceChangeNotifiesUsersOfThatFuelOnce() throws Exception {
        TestUser petrolUser = register();
        addVehicle(petrolUser, "petrol");
        addVehicle(petrolUser, "petrol");
        TestUser lpgUser = register();
        addVehicle(lpgUser, "lpg");
        TestUser withoutVehicle = register();

        updatePetrol(createUserWithRole("ADMIN"), "45.2").andExpect(status().isOk());

        performAs(petrolUser, get(NOTIFICATIONS))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].type").value("fuel_price_change"))
                .andExpect(jsonPath("$.content[0].payload.length()").value(3))
                .andExpect(jsonPath("$.content[0].payload.fuelType").value("petrol"))
                .andExpect(jsonPath("$.content[0].payload.oldPrice").value(42.0))
                .andExpect(jsonPath("$.content[0].payload.newPrice").value(45.2))
                .andExpect(jsonPath("$.content[0].isRead").value(false))
                .andExpect(jsonPath("$.content[0].createdAt").isNotEmpty())
                .andExpect(jsonPath("$.content[0].readAt", nullValue()));
        assertEquals(0, notificationCount(lpgUser));
        assertEquals(0, notificationCount(withoutVehicle));
    }

    @Test
    @DisplayName("N2: aynı fiyatın teyidi bildirim üretmez")
    void n2ConfirmationCreatesNoNotification() throws Exception {
        TestUser user = register();
        addVehicle(user, "petrol");

        updatePetrol(createUserWithRole("ADMIN"), "42").andExpect(status().isOk());

        assertEquals(0, notificationCount(user));
    }

    @Test
    @DisplayName("N3: tercihi kapalı ve engelli kullanıcıya bildirim yazılmaz; eskiler kalır")
    void n3OptedOutAndBlockedUsersAreSkipped() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser optedOut = register();
        addVehicle(optedOut, "petrol");
        TestUser blocked = register();
        addVehicle(blocked, "petrol");
        updatePetrol(admin, "43").andExpect(status().isOk());

        setFuelPriceAlerts(optedOut, false).andExpect(status().isOk());
        performAs(admin, put("/api/admin/users/" + blocked.id() + "/block")).andExpect(status().isOk());
        updatePetrol(admin, "44").andExpect(status().isOk());

        assertEquals(1, notificationCount(optedOut));
        assertEquals(1, notificationCount(blocked));
    }

    @Test
    @DisplayName("N4: onay ve ret sahibine birer bildirim yazar; onayda katalog adı, rette not")
    void n4SuggestionReviewNotifiesOwner() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();
        setFuelPriceAlerts(user, false).andExpect(status().isOk()); // öneri bildirimi tercihe bağlı değil
        long approved = submit(user, BRAND + "g"); // yönetici yazımı düzeltir
        long rejected = submit(user, BRAND);

        long trimId = json(approve(admin, approved).andExpect(status().isOk())).get("approvedTrimId").asLong();
        performAs(admin, withJson(put("/api/admin/suggestions/" + rejected + "/reject"),
                Map.of("adminNote", "Katalogda var"))).andExpect(status().isOk());

        performAs(user, get(NOTIFICATIONS))
                .andExpect(jsonPath("$.content[*].type", contains("suggestion_rejected", "suggestion_approved")))
                .andExpect(jsonPath("$.content[0].payload.length()").value(3))
                .andExpect(jsonPath("$.content[0].payload.brandName").value(BRAND))
                .andExpect(jsonPath("$.content[0].payload.modelName").value("T10X"))
                .andExpect(jsonPath("$.content[0].payload.adminNote").value("Katalogda var"))
                .andExpect(jsonPath("$.content[1].payload.length()").value(3))
                .andExpect(jsonPath("$.content[1].payload.brandName").value(BRAND))
                .andExpect(jsonPath("$.content[1].payload.modelName").value("T10X"))
                .andExpect(jsonPath("$.content[1].payload.trimId").value(trimId));
        assertEquals(0, notificationCount(admin));
        // Bildirimden açılan arama aracı bulmalıdır
        mockMvc.perform(get("/api/vehicles/search").param("q", BRAND + " T10X"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[*].trimId", contains((int) trimId)));
    }

    @Test
    @DisplayName("N4: hesabı silinmiş kullanıcının önerisi bildirim üretmez")
    void n4DeletedAccountGetsNothing() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();
        long suggestion = submit(user, BRAND);
        deleteAccount(user);

        approve(admin, suggestion).andExpect(status().isOk());

        assertEquals(0, totalNotifications());
    }

    @Test
    @DisplayName("N5: bildirim yazılamasa da fiyat ve öneri incelemesi kalıcıdır; kullanıcı bilgisi loglanmaz")
    void n5NotificationFailureDoesNotAffectSource(CapturedOutput output) throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();
        addVehicle(user, "petrol");
        long suggestion = submit(user, BRAND);
        jdbcTemplate.execute(
                "ALTER TABLE notifications ADD CONSTRAINT chk_it_write_fails CHECK (user_id < 0) NOT VALID");
        try {
            updatePetrol(admin, "45.2").andExpect(status().isOk());
            performAs(admin, withJson(put("/api/admin/suggestions/" + suggestion + "/reject"),
                    Map.of("adminNote", "Gizli kalmalı"))).andExpect(status().isOk());
        } finally {
            jdbcTemplate.execute("ALTER TABLE notifications DROP CONSTRAINT chk_it_write_fails");
        }

        assertEquals(0, new BigDecimal("45.2").compareTo(jdbcTemplate.queryForObject(
                "SELECT price_tl FROM fuel_prices WHERE fuel_type = 'petrol'", BigDecimal.class)));
        performAs(user, get("/api/me/suggestions")).andExpect(jsonPath("$[0].status").value("rejected"));
        assertEquals(0, totalNotifications());
        assertTrue(output.getAll().contains("Bildirim yazılamadı (fuel_price_change)"));
        assertTrue(output.getAll().contains("Bildirim yazılamadı (suggestion_rejected)"));
        assertFalse(output.getAll().contains("Gizli kalmalı"));
        assertFalse(output.getAll().contains("Failing row"));
        assertFalse(output.getAll().contains(user.email()));
    }

    @Test
    @DisplayName("N6: liste yeniden eskiye ve sayfalı; okundu, tümü okundu ve silme sayıları doğru")
    void n6ListReadAndDelete() throws Exception {
        TestUser user = register();
        TestUser other = register();
        int oldest = addNotification(user, "3 days");
        int sameTimeFirst = addNotification(user, "1 day");
        int sameTimeSecond = addNotification(user, "1 day");
        jdbcTemplate.update("UPDATE notifications SET created_at = (SELECT created_at FROM notifications WHERE id = ?) "
                + "WHERE id = ?", sameTimeFirst, sameTimeSecond);
        addNotification(other, "1 hour");

        performAs(user, get(NOTIFICATIONS))
                .andExpect(jsonPath("$.size").value(20))
                .andExpect(jsonPath("$.content[*].id", contains(sameTimeSecond, sameTimeFirst, oldest)));
        performAs(user, get(NOTIFICATIONS + "?size=2&page=1"))
                .andExpect(jsonPath("$.totalPages").value(2))
                .andExpect(jsonPath("$.content[*].id", contains(oldest)));
        expectUnread(user, 3);

        String readAt = json(performAs(user, patch(NOTIFICATIONS + "/" + oldest + "/read"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isRead").value(true))
                .andExpect(jsonPath("$.readAt").isNotEmpty())).get("readAt").asText();
        expectUnread(user, 2);
        String storedReadAt = readAtOf(oldest);
        performAs(user, patch(NOTIFICATIONS + "/" + oldest + "/read")).andExpect(status().isOk());
        assertEquals(storedReadAt, readAtOf(oldest));
        assertFalse(readAt.isEmpty());

        performAs(user, patch(NOTIFICATIONS + "/read-all")).andExpect(status().isNoContent());
        expectUnread(user, 0);
        expectUnread(other, 1);
        assertEquals(storedReadAt, readAtOf(oldest));

        performAs(user, delete(NOTIFICATIONS + "/" + sameTimeFirst)).andExpect(status().isNoContent());
        performAs(user, delete(NOTIFICATIONS + "/" + sameTimeFirst)).andExpect(status().isNotFound());
        performAs(user, get(NOTIFICATIONS))
                .andExpect(jsonPath("$.content[*].id", contains(sameTimeSecond, oldest)));
        for (String query : new String[]{"size=0", "size=101", "page=-1"}) {
            performAs(user, get(NOTIFICATIONS + "?" + query))
                    .andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
        }
    }

    @Test
    @DisplayName("N7: başkasının bildirimi 404 ve değişmez; tokensız istek 401")
    void n7OwnershipAndAuthentication() throws Exception {
        TestUser owner = register();
        TestUser other = register();
        int id = addNotification(owner, "1 hour");

        for (MockHttpServletRequestBuilder request : List.of(
                patch(NOTIFICATIONS + "/" + id + "/read"), delete(NOTIFICATIONS + "/" + id))) {
            performAs(other, request)
                    .andExpect(status().isNotFound())
                    .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"));
        }
        expectUnread(owner, 1);

        for (MockHttpServletRequestBuilder request : List.of(get(NOTIFICATIONS),
                get(NOTIFICATIONS + "/unread-count"), patch(NOTIFICATIONS + "/" + id + "/read"),
                patch(NOTIFICATIONS + "/read-all"), delete(NOTIFICATIONS + "/" + id), get(PREFERENCES),
                withJson(put(PREFERENCES), Map.of("fuelPriceAlerts", false)))) {
            mockMvc.perform(request)
                    .andExpect(status().isUnauthorized())
                    .andExpect(jsonPath("$.error").value("UNAUTHORIZED"));
        }
    }

    @Test
    @DisplayName("N8: tercih satırı yokken true; değişiklik kalıcı; boş tercih 400")
    void n8Preferences() throws Exception {
        TestUser user = register();
        performAs(user, get(PREFERENCES)).andExpect(status().isOk())
                .andExpect(jsonPath("$.fuelPriceAlerts").value(true));
        assertEquals(0, countRows("notification_preferences", "user_id", user.id()));

        for (boolean value : new boolean[]{false, true, false}) {
            setFuelPriceAlerts(user, value).andExpect(status().isOk())
                    .andExpect(jsonPath("$.fuelPriceAlerts").value(value));
            performAs(user, get(PREFERENCES)).andExpect(jsonPath("$.fuelPriceAlerts").value(value));
        }
        assertEquals(1, countRows("notification_preferences", "user_id", user.id()));

        performAs(user, put(PREFERENCES).contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"))
                .andExpect(jsonPath("$.fields", contains("fuelPriceAlerts")));
    }

    @Test
    @DisplayName("N9: bakım 90 günden eski bildirimi siler, yenisini bırakır")
    void n9CleanupDeletesOldNotifications() throws Exception {
        TestUser user = register();
        addNotification(user, "91 days");
        int recent = addNotification(user, "89 days");

        cleanup().andExpect(jsonPath("$.deletedNotifications").value(1));

        performAs(user, get(NOTIFICATIONS)).andExpect(jsonPath("$.content[*].id", contains(recent)));
        cleanup().andExpect(jsonPath("$.deletedNotifications").value(0));
    }

    @Test
    @DisplayName("N9: hesap silinince bildirimler ve tercih silinir")
    void n9AccountDeletionRemovesNotifications() throws Exception {
        TestUser user = register();
        addNotification(user, "1 hour");
        setFuelPriceAlerts(user, false).andExpect(status().isOk());

        deleteAccount(user);

        assertEquals(0, notificationCount(user));
        assertEquals(0, countRows("notification_preferences", "user_id", user.id()));
    }

    private ResultActions updatePetrol(TestUser admin, String price) throws Exception {
        return performAs(admin, withJson(put("/api/admin/fuel/prices"), Map.of("items",
                List.of(Map.of("fuelType", "petrol", "priceTl", new BigDecimal(price))))));
    }

    private ResultActions setFuelPriceAlerts(TestUser user, boolean value) throws Exception {
        return performAs(user, withJson(put(PREFERENCES), Map.of("fuelPriceAlerts", value)));
    }

    private ResultActions cleanup() throws Exception {
        return mockMvc.perform(post("/api/internal/maintenance/cleanup")
                .header("X-Maintenance-Token", MAINTENANCE_TOKEN)).andExpect(status().isOk());
    }

    private void expectUnread(TestUser user, int count) throws Exception {
        performAs(user, get(NOTIFICATIONS + "/unread-count"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.count").value(count));
    }

    private void addVehicle(TestUser user, String activeFuelType) throws Exception {
        performAs(user, withJson(post("/api/me/vehicles"),
                Map.of("trimId", anyTrimId("petrol"), "activeFuelType", activeFuelType)))
                .andExpect(status().isCreated());
    }

    private long submit(TestUser user, String brand) throws Exception {
        return json(performAs(user, withJson(post("/api/vehicles/suggestions"),
                Map.of("brandName", brand, "modelName", "T10X")))
                .andExpect(status().isCreated())).get("id").asLong();
    }

    private ResultActions approve(TestUser admin, long id) throws Exception {
        return performAs(admin, withJson(put("/api/admin/suggestions/" + id + "/approve"),
                Map.of("brandName", BRAND, "modelName", "T10X", "trim", Map.of("engineFuelType", "petrol",
                        "consumptionCityL100km", 7, "consumptionHighwayL100km", 5))));
    }

    private void deleteAccount(TestUser user) throws Exception {
        performAs(user, withJson(delete("/api/me"), Map.of("password", PASSWORD))).andExpect(status().isNoContent());
    }

    /** @param age oluşturulmasından bu yana geçen süre (PostgreSQL INTERVAL) */
    private int addNotification(TestUser user, String age) {
        return jdbcTemplate.queryForObject("""
                INSERT INTO notifications (user_id, type, payload, created_at)
                VALUES (?, 'suggestion_rejected', '{"brandName":"Ford","modelName":"Focus","adminNote":"Not"}',
                        LOCALTIMESTAMP - CAST(? AS INTERVAL)) RETURNING id""", Integer.class, user.id(), age);
    }

    private String readAtOf(int id) {
        return jdbcTemplate.queryForObject("SELECT read_at::text FROM notifications WHERE id = ?", String.class, id);
    }

    private long notificationCount(TestUser user) {
        return countRows("notifications", "user_id", user.id());
    }

    private int totalNotifications() {
        return jdbcTemplate.queryForObject("SELECT COUNT(*) FROM notifications", Integer.class);
    }
}
