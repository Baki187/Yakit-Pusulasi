package com.yolhesaplayici.it;

import com.fasterxml.jackson.databind.JsonNode;
import com.yolhesaplayici.dto.BrandRequestDto;
import com.yolhesaplayici.dto.FuelPriceUpdateItemDto;
import com.yolhesaplayici.service.CatalogAdminService;
import com.yolhesaplayici.service.FuelPriceService;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

import java.math.BigDecimal;
import java.net.URI;
import java.util.List;
import java.util.Map;

import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.nullValue;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Denetim kaydının yazılması ve listelenmesi. */
class AuditLogIT extends AbstractIntegrationTest {

    private static final String AUDIT_LOGS = "/api/admin/audit-logs";
    private static final String CATALOG = "/api/admin/catalog";
    private static final String BRAND = TEST_BRAND_PREFIX + "Denetim";
    private static final Map<String, Object> TRIM = Map.of("trimName", "V2", "year", 2024,
            "engineFuelType", "electric", "consumptionCityL100km", 16.9, "consumptionHighwayL100km", 19.5,
            "electricRangeKm", 523);
    private static final String NEW_PASSWORD = "yeniParola1";
    private static final String ADMIN_NOTE = "gizli yönetici notu";

    @Autowired
    CatalogAdminService catalogAdminService;
    @Autowired
    FuelPriceService fuelPriceService;
    @Autowired
    PlatformTransactionManager transactionManager;

    @Test
    @DisplayName("A4: kimlik olayları kaydedilir; kayıtlı olmayan e-posta kayıt üretmez")
    void a4AuthenticationEvents() throws Exception {
        TestUser user = register();
        login(user.email(), PASSWORD).andExpect(status().isOk());
        login(user.email(), WRONG_PASSWORD).andExpect(status().isUnauthorized());
        login(uniqueEmail(), WRONG_PASSWORD).andExpect(status().isUnauthorized());
        postJson("/api/auth/logout", Map.of("refreshToken", user.refreshToken())).andExpect(status().isNoContent());
        changePassword(user).andExpect(status().isOk());

        String self = "|" + user.id() + "|user|" + user.id() + "|null";
        assertEquals(List.of("REGISTER" + self, "LOGIN" + self, "LOGIN_FAILED" + self, "LOGOUT" + self,
                "PASSWORD_CHANGED" + self), rows());
    }

    @Test
    @DisplayName("A4: iptal edilmiş token'ın yeniden kullanımı, istek reddedilse de kaydedilir; yapan boş")
    void a4TokenReuse() throws Exception {
        TestUser user = register();
        refresh(user.refreshToken()).andExpect(status().isOk());
        clearLogs();

        refresh(user.refreshToken()).andExpect(status().isUnauthorized());

        assertEquals(List.of("TOKEN_REUSE_DETECTED|null|user|" + user.id() + "|null"), rows());
    }

    @Test
    @DisplayName("A5: rol, engel, fiyat ve ayar olaylarının hedefi ve ayrıntısı")
    void a5UserPriceAndSettingEvents() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");
        TestUser user = register();
        String users = "/api/admin/users/" + user.id();
        clearLogs();

        performAs(owner, withJson(put(users + "/role"), Map.of("role", "ADMIN"))).andExpect(status().isOk());
        performAs(owner, withJson(put(users + "/role"), Map.of("role", "ADMIN"))).andExpect(status().isOk()); // aynı rol
        performAs(owner, put(users + "/block")).andExpect(status().isOk());
        performAs(owner, put(users + "/unblock")).andExpect(status().isOk());
        performAs(owner, withJson(put("/api/admin/fuel/prices"), Map.of("items", List.of(
                Map.of("fuelType", "lpg", "priceTl", 23.5))))).andExpect(status().isOk());
        performAs(owner, withJson(put("/api/admin/fuel/prices"), Map.of("items", List.of(
                Map.of("fuelType", "lpg", "priceTl", 23.5))))).andExpect(status().isOk()); // teyit
        performAs(owner, withJson(put("/api/admin/settings"), Map.of("settings", List.of(
                Map.of("key", "max_route_stops", "value", 3))))).andExpect(status().isOk());

        String actor = "|" + owner.id() + "|";
        assertEquals(List.of(
                "ROLE_ASSIGNED" + actor + "user|" + user.id() + "|{\"to\": \"ADMIN\", \"from\": \"USER\"}",
                "USER_BLOCKED" + actor + "user|" + user.id() + "|null",
                "USER_UNBLOCKED" + actor + "user|" + user.id() + "|null",
                "FUEL_PRICE_UPDATED" + actor + "fuel_price|lpg|{\"to\": \"23.500\", \"from\": \"18.500\"}",
                "FUEL_PRICE_UPDATED" + actor + "fuel_price|lpg|{\"to\": \"23.500\", \"from\": \"23.500\"}",
                "SETTING_CHANGED" + actor + "setting|max_route_stops|{\"to\": \"3\", \"from\": \"8\"}"), rows());
    }

    @Test
    @DisplayName("A5: iki yakıt türü tek istekte güncellenince iki kayıt yazılır")
    void a5OneRowPerFuelType() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        clearLogs();

        performAs(admin, withJson(put("/api/admin/fuel/prices"), Map.of("items", List.of(
                Map.of("fuelType", "petrol", "priceTl", 50), Map.of("fuelType", "diesel", "priceTl", 41)))))
                .andExpect(status().isOk());

        assertEquals(List.of("diesel", "petrol"), jdbcTemplate.queryForList(
                "SELECT target_id FROM audit_logs ORDER BY target_id", String.class));
    }

    @Test
    @DisplayName("A5: katalog olayları işlem ve adı taşır")
    void a5CatalogEvents() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        clearLogs();

        long brand = id(performAs(admin, withJson(post(CATALOG + "/brands"), Map.of("name", BRAND))));
        long model = id(performAs(admin, withJson(post(CATALOG + "/brands/" + brand + "/models"), Map.of("name", "M"))));
        long trim = id(performAs(admin, withJson(post(CATALOG + "/models/" + model + "/trims"), TRIM)));
        performAs(admin, withJson(put(CATALOG + "/brands/" + brand), Map.of("name", BRAND, "country", "Türkiye")))
                .andExpect(status().isOk());
        performAs(admin, withJson(put(CATALOG + "/models/" + model), Map.of("name", "M2"))).andExpect(status().isOk());
        performAs(admin, withJson(put(CATALOG + "/trims/" + trim), TRIM)).andExpect(status().isOk());
        performAs(admin, delete(CATALOG + "/trims/" + trim)).andExpect(status().isNoContent());
        performAs(admin, delete(CATALOG + "/models/" + model)).andExpect(status().isNoContent());
        performAs(admin, delete(CATALOG + "/brands/" + brand)).andExpect(status().isNoContent());

        String actor = "CATALOG_CHANGED|" + admin.id() + "|";
        assertEquals(List.of(
                actor + "brand|" + brand + "|" + operation("create", BRAND),
                actor + "model|" + model + "|" + operation("create", BRAND + " M"),
                actor + "trim|" + trim + "|" + operation("create", BRAND + " M (2024) V2"),
                actor + "brand|" + brand + "|" + operation("update", BRAND),
                actor + "model|" + model + "|" + operation("update", BRAND + " M2"),
                actor + "trim|" + trim + "|" + operation("update", BRAND + " M2 (2024) V2"),
                actor + "trim|" + trim + "|" + operation("delete", BRAND + " M2 (2024) V2"),
                actor + "model|" + model + "|" + operation("delete", BRAND + " M2"),
                actor + "brand|" + brand + "|" + operation("delete", BRAND)), rows());
    }

    @Test
    @DisplayName("A5: tarife olayları; pasif yapma silme olarak yazılır")
    void a5TollEvents() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        clearLogs();
        Map<String, Object> pointBody = Map.of("name", "Köprü", "type", "bridge", "latitude", 41.05, "longitude", 29.0,
                "detectionRadiusM", 300, "priceTl", 59, "tariffDate", "2026-12-01", "active", true);
        Map<String, Object> roadBody = Map.of("name", "Otoyol", "roadRef", "O-4", "fullPriceTl", 100,
                "lengthKm", 111.2, "tariffDate", "2026-12-01", "active", true);

        long point = id(performAs(admin, withJson(post("/api/admin/tolls/points"), pointBody)));
        long road = id(performAs(admin, withJson(post("/api/admin/tolls/roads"), roadBody)));
        performAs(admin, withJson(put("/api/admin/tolls/points/" + point), pointBody)).andExpect(status().isOk());
        performAs(admin, withJson(put("/api/admin/tolls/roads/" + road), roadBody)).andExpect(status().isOk());
        performAs(admin, delete("/api/admin/tolls/points/" + point)).andExpect(status().isNoContent());
        performAs(admin, delete("/api/admin/tolls/roads/" + road)).andExpect(status().isNoContent());

        String actor = "TOLL_UPDATED|" + admin.id() + "|";
        assertEquals(List.of(
                actor + "toll_point|" + point + "|" + operation("create", "Köprü"),
                actor + "toll_road|" + road + "|" + operation("create", "Otoyol"),
                actor + "toll_point|" + point + "|" + operation("update", "Köprü"),
                actor + "toll_road|" + road + "|" + operation("update", "Otoyol"),
                actor + "toll_point|" + point + "|" + operation("delete", "Köprü"),
                actor + "toll_road|" + road + "|" + operation("delete", "Otoyol")), rows());
    }

    @Test
    @DisplayName("A5: öneri onayı ve reddinde hedef öneridir; yönetici notu yazılmaz")
    void a5SuggestionEvents() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();
        long approved = submitSuggestion(user);
        long rejected = submitSuggestion(user);
        clearLogs();

        approve(admin, approved).andExpect(status().isOk());
        reject(admin, rejected).andExpect(status().isOk());

        String details = "|{\"name\": \"" + BRAND + " T10X\"}";
        assertEquals(List.of(
                "SUGGESTION_APPROVED|" + admin.id() + "|vehicle_suggestion|" + approved + details,
                "SUGGESTION_REJECTED|" + admin.id() + "|vehicle_suggestion|" + rejected + details), rows());
    }

    @Test
    @DisplayName("A6: reddedilen (409) ve geri alınan işlem kayıt bırakmaz")
    void a6RolledBackOperationLeavesNoRow() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        id(performAs(admin, withJson(post(CATALOG + "/brands"), Map.of("name", BRAND))));
        clearLogs();

        performAs(admin, withJson(post(CATALOG + "/brands"), Map.of("name", BRAND))).andExpect(status().isConflict());
        new TransactionTemplate(transactionManager).executeWithoutResult(status -> {
            fuelPriceService.update(admin.id(), List.of(new FuelPriceUpdateItemDto("lpg", BigDecimal.TEN)));
            assertEquals(1, rows().size()); // aynı işlemin içinde kayıt yazılmıştır
            status.setRollbackOnly();
        });

        assertEquals(List.of(), rows());
    }

    @Test
    @DisplayName("Denetim kaydı yazılamazsa işlem tamamlanmaz")
    void failedAuditRollsBackOperation() {
        // Var olmayan yapan kullanıcı: yalnızca audit_logs yabancı anahtarı reddeder
        assertThrows(DataIntegrityViolationException.class,
                () -> catalogAdminService.createBrand(999_999L, new BrandRequestDto(BRAND, null)));

        assertEquals(0, jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM brands WHERE name = ?", Integer.class, BRAND));
    }

    @Test
    @DisplayName("A7: hesap silinince kayıtlar kalır, yapan ve hedef adı boşalır")
    void a7AccountDeletionKeepsRows() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");
        TestUser user = register();
        clearLogs();
        login(user.email(), PASSWORD).andExpect(status().isOk());
        performAs(user, withJson(delete("/api/me"), Map.of("password", PASSWORD))).andExpect(status().isNoContent());

        String target = "|null|user|" + user.id() + "|null";
        assertEquals(List.of("LOGIN" + target, "ACCOUNT_DELETED" + target), rows());
        performAs(owner, get(AUDIT_LOGS)).andExpect(status().isOk())
                .andExpect(jsonPath("$.content[0].action").value("ACCOUNT_DELETED"))
                .andExpect(jsonPath("$.content[0].actorUserId", nullValue()))
                .andExpect(jsonPath("$.content[0].actorName", nullValue()))
                .andExpect(jsonPath("$.content[0].targetId").value(user.id().toString()))
                .andExpect(jsonPath("$.content[0].targetName", nullValue()));
    }

    @Test
    @DisplayName("A8: liste yeniden eskiye; ad, hedef ve ayrıntı; boş ayrıntı alanı yazılmaz")
    void a8ListContent() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");
        TestUser user = register(uniqueEmail(), "Hedef Kişi");
        clearLogs();
        performAs(owner, put("/api/admin/users/" + user.id() + "/block")).andExpect(status().isOk());
        id(performAs(owner, withJson(post(CATALOG + "/brands"), Map.of("name", BRAND))));

        JsonNode page = json(performAs(owner, get(AUDIT_LOGS)).andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElements").value(2))
                .andExpect(jsonPath("$.size").value(20))
                .andExpect(jsonPath("$.content[*].action", contains("CATALOG_CHANGED", "USER_BLOCKED")))
                .andExpect(jsonPath("$.content[0].targetType").value("brand"))
                .andExpect(jsonPath("$.content[0].targetName").value(BRAND))
                .andExpect(jsonPath("$.content[0].details.operation").value("create"))
                .andExpect(jsonPath("$.content[0].details.from").doesNotExist())
                .andExpect(jsonPath("$.content[1].actorUserId").value(owner.id()))
                .andExpect(jsonPath("$.content[1].actorName").value("Test Kullanıcısı"))
                .andExpect(jsonPath("$.content[1].targetName").value("Hedef Kişi"))
                .andExpect(jsonPath("$.content[1].details", nullValue()))
                .andExpect(jsonPath("$.content[1].createdAt").isNotEmpty()));
        assertFalse(page.toString().contains("@"), "Yanıt e-posta içermemeli");
    }

    @Test
    @DisplayName("A8: olay ve tarih filtresi (iki uç dahil), sayfalama")
    void a8FiltersAndPaging() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");
        clearLogs();
        insertLog("LOGIN", "2026-03-09 23:59:59.999");
        insertLog("LOGIN", "2026-03-10 00:00:00");
        insertLog("LOGOUT", "2026-03-11 12:00:00");
        insertLog("LOGIN", "2026-03-12 23:59:59.999");
        insertLog("LOGIN", "2026-03-13 00:00:00");

        expectTotal(owner, "", 5);
        expectTotal(owner, "?action=LOGIN", 4);
        expectTotal(owner, "?action=LOGIN_FAILED", 0);
        expectTotal(owner, "?from=2026-03-10&to=2026-03-12", 3);
        expectTotal(owner, "?from=2026-03-11&to=2026-03-11", 1);
        expectTotal(owner, "?from=2026-03-12", 2);
        expectTotal(owner, "?to=2026-03-10", 2);
        expectTotal(owner, "?action=LOGIN&from=2026-03-10&to=2026-03-12", 2);
        expectTotal(owner, "?from=0001-01-01&to=%2B999999999-12-31", 5);

        performAs(owner, get(AUDIT_LOGS + "?page=1&size=2")).andExpect(status().isOk())
                .andExpect(jsonPath("$.content[*].createdAt",
                        contains("2026-03-11T12:00:00", "2026-03-10T00:00:00")))
                .andExpect(jsonPath("$.page").value(1))
                .andExpect(jsonPath("$.totalPages").value(3));
    }

    @Test
    @DisplayName("A8: hatalı filtre 400")
    void a8InvalidFilters() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");

        expectInvalid(owner, "?action=YOK").andExpect(jsonPath("$.fields", contains("action")));
        expectInvalid(owner, "?from=2026-03-11&to=2026-03-10").andExpect(jsonPath("$.fields", contains("from")));
        for (String query : List.of("?from=dun", "?to=2026-13-01", "?page=-1", "?size=0", "?size=101")) {
            expectInvalid(owner, query);
        }
    }

    @Test
    @DisplayName("Denetim kaydını değiştiren veya silen uç yoktur")
    void rowsCannotBeChanged() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");
        long id = jdbcTemplate.queryForObject("SELECT MAX(id) FROM audit_logs", Long.class);

        performAs(owner, delete(AUDIT_LOGS)).andExpect(status().isMethodNotAllowed());
        performAs(owner, withJson(put(AUDIT_LOGS + "/" + id), Map.of("action", "LOGIN")))
                .andExpect(status().isNotFound());
        performAs(owner, delete(AUDIT_LOGS + "/" + id)).andExpect(status().isNotFound());
        assertEquals(1, countRows("audit_logs", "id", id));
    }

    @Test
    @DisplayName("A15: bütün olaylardan sonra tabloda e-posta, parola, token ve yönetici notu yok")
    void a15NoPersonalDataOrSecrets() throws Exception {
        TestUser owner = createUserWithRole("SUPER_ADMIN");
        TestUser user = register();
        login(user.email(), WRONG_PASSWORD).andExpect(status().isUnauthorized());
        JsonNode session = json(login(user.email(), PASSWORD).andExpect(status().isOk()));
        refresh(user.refreshToken()).andExpect(status().isOk());
        refresh(user.refreshToken()).andExpect(status().isUnauthorized());
        approve(owner, submitSuggestion(user)).andExpect(status().isOk());
        reject(owner, submitSuggestion(user)).andExpect(status().isOk());
        performAs(owner, withJson(put("/api/admin/users/" + user.id() + "/role"), Map.of("role", "ADMIN")))
                .andExpect(status().isOk());
        JsonNode changed = json(changePassword(user).andExpect(status().isOk()));
        postJson("/api/auth/logout", Map.of("refreshToken", changed.get("refreshToken").asText()))
                .andExpect(status().isNoContent());
        performAs(user, withJson(delete("/api/me"), Map.of("password", NEW_PASSWORD)))
                .andExpect(status().isNoContent());

        String table = String.join("\n", jdbcTemplate.queryForList("SELECT a::text FROM audit_logs a", String.class));
        for (String expected : List.of("LOGIN_FAILED", "TOKEN_REUSE_DETECTED", "SUGGESTION_REJECTED",
                "PASSWORD_CHANGED", "ACCOUNT_DELETED")) {
            assertTrue(table.contains(expected), expected + " kaydı yok");
        }
        for (String secret : List.of("@", user.email(), PASSWORD, WRONG_PASSWORD, NEW_PASSWORD, user.accessToken(),
                user.refreshToken(), session.get("refreshToken").asText(), changed.get("accessToken").asText(),
                changed.get("refreshToken").asText(), "$2a$", ADMIN_NOTE)) {
            assertFalse(table.contains(secret), "Denetim kaydında gizli veya kişisel veri var");
        }
    }

    // --- yardımcılar ---

    /** Yazılış sırasıyla: olay|yapan|hedef türü|hedef|ayrıntı */
    private List<String> rows() {
        return jdbcTemplate.query("SELECT * FROM audit_logs ORDER BY id", (row, n) -> String.join("|",
                row.getString("action"), String.valueOf(row.getObject("actor_user_id")),
                String.valueOf(row.getString("target_type")), String.valueOf(row.getString("target_id")),
                String.valueOf(row.getString("details"))));
    }

    /** jsonb metninde kısa anahtar önce gelir. */
    private static String operation(String operation, String name) {
        return "{\"name\": \"" + name + "\", \"operation\": \"" + operation + "\"}";
    }

    private void clearLogs() {
        jdbcTemplate.update("DELETE FROM audit_logs");
    }

    private void insertLog(String action, String createdAt) {
        jdbcTemplate.update("INSERT INTO audit_logs (action, created_at) VALUES (?, CAST(? AS TIMESTAMP))",
                action, createdAt);
    }

    private void expectTotal(TestUser user, String query, int total) throws Exception {
        performAs(user, get(URI.create(AUDIT_LOGS + query))).andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElements").value(total));
    }

    private ResultActions expectInvalid(TestUser user, String query) throws Exception {
        return performAs(user, get(AUDIT_LOGS + query)).andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
    }

    private long id(ResultActions created) throws Exception {
        return json(created.andExpect(status().isCreated())).get("id").asLong();
    }

    private ResultActions changePassword(TestUser user) throws Exception {
        return performAs(user, withJson(put("/api/me/password"),
                Map.of("currentPassword", PASSWORD, "newPassword", NEW_PASSWORD)));
    }

    private long submitSuggestion(TestUser user) throws Exception {
        return id(performAs(user, withJson(post("/api/vehicles/suggestions"),
                Map.of("brandName", BRAND, "modelName", "T10X"))));
    }

    private ResultActions approve(TestUser admin, long id) throws Exception {
        return performAs(admin, withJson(put("/api/admin/suggestions/" + id + "/approve"),
                Map.of("brandName", BRAND, "modelName", "T10X", "trim", TRIM, "adminNote", ADMIN_NOTE)));
    }

    private ResultActions reject(TestUser admin, long id) throws Exception {
        return performAs(admin, withJson(put("/api/admin/suggestions/" + id + "/reject"),
                Map.of("adminNote", ADMIN_NOTE)));
    }
}
