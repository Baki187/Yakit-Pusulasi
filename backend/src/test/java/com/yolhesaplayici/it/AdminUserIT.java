package com.yolhesaplayici.it;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.web.bind.annotation.RequestMethod;
import org.springframework.web.servlet.mvc.method.RequestMappingInfo;
import org.springframework.web.servlet.mvc.method.annotation.RequestMappingHandlerMapping;

import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeSet;

import static org.hamcrest.Matchers.contains;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.request;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class AdminUserIT extends AbstractIntegrationTest {

    /** Yeni bir yönetim ucu eklendiğinde buraya da yazılmalıdır; T11 eksik ucu yakalar. */
    private static final Set<String> ADMIN_ENDPOINTS = Set.of(
            "GET /api/admin/suggestions",
            "PUT /api/admin/suggestions/{id}/approve",
            "PUT /api/admin/suggestions/{id}/reject",
            "POST /api/admin/catalog/brands",
            "PUT /api/admin/catalog/brands/{id}",
            "DELETE /api/admin/catalog/brands/{id}",
            "POST /api/admin/catalog/brands/{brandId}/models",
            "PUT /api/admin/catalog/models/{id}",
            "DELETE /api/admin/catalog/models/{id}",
            "POST /api/admin/catalog/models/{modelId}/trims",
            "PUT /api/admin/catalog/trims/{id}",
            "DELETE /api/admin/catalog/trims/{id}",
            "GET /api/admin/fuel/prices",
            "PUT /api/admin/fuel/prices",
            "POST /api/admin/fuel/prices/sync",
            "GET /api/admin/tolls",
            "POST /api/admin/tolls/points",
            "PUT /api/admin/tolls/points/{id}",
            "DELETE /api/admin/tolls/points/{id}",
            "POST /api/admin/tolls/roads",
            "PUT /api/admin/tolls/roads/{id}",
            "DELETE /api/admin/tolls/roads/{id}",
            "GET /api/admin/users",
            "GET /api/admin/users/{id}",
            "PUT /api/admin/users/{id}/block",
            "PUT /api/admin/users/{id}/unblock",
            "PUT /api/admin/users/{id}/role",
            "GET /api/admin/stats",
            "GET /api/admin/audit-logs",
            "GET /api/admin/settings",
            "PUT /api/admin/settings");

    @Autowired
    private RequestMappingHandlerMapping requestMappingHandlerMapping;

    @Test
    @DisplayName("T6: engellenen kullanıcı giriş yapamaz, eski token'ları çalışmaz; engel kalkınca girer")
    void t6BlockedUserLosesAccess() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();
        performAs(user, get("/api/me")).andExpect(status().isOk()); // yetkiler önbelleğe girsin

        block(admin, user.id()).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("blocked"));

        login(user.email(), PASSWORD)
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error").value("ACCOUNT_BLOCKED"));
        performAs(user, get("/api/me"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error").value("ACCOUNT_BLOCKED"));
        refresh(user.refreshToken())
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("REFRESH_TOKEN_INVALID"));

        unblock(admin, user.id()).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("active"));
        login(user.email(), PASSWORD).andExpect(status().isOk());
    }

    @Test
    @DisplayName("T11: USER token'ıyla tüm /api/admin/** uçları 403")
    void t11UserCannotReachAnyAdminEndpoint() throws Exception {
        assertEquals(new TreeSet<>(ADMIN_ENDPOINTS), registeredAdminEndpoints());
        TestUser user = register();

        for (String endpoint : ADMIN_ENDPOINTS) {
            String[] parts = endpoint.split(" ");
            // Gövde doğrulaması yetki denetiminden önce çalışır; 403 görmek için gövde geçerli olmalıdır
            String body = switch (parts[1]) {
                case "/api/admin/suggestions/{id}/approve" ->
                        "{\"brandName\":\"X\",\"modelName\":\"Y\",\"trim\":{\"engineFuelType\":\"petrol\"}}";
                case "/api/admin/suggestions/{id}/reject" -> "{\"adminNote\":\"Not\"}";
                case "/api/admin/catalog/brands", "/api/admin/catalog/brands/{id}",
                     "/api/admin/catalog/brands/{brandId}/models", "/api/admin/catalog/models/{id}" ->
                        "{\"name\":\"X\"}";
                case "/api/admin/catalog/models/{modelId}/trims", "/api/admin/catalog/trims/{id}" ->
                        "{\"engineFuelType\":\"petrol\"}";
                case "/api/admin/tolls/points", "/api/admin/tolls/points/{id}" ->
                        "{\"name\":\"Deneme\",\"type\":\"bridge\",\"latitude\":41,\"longitude\":29,"
                                + "\"detectionRadiusM\":300,\"priceTl\":1,\"tariffDate\":\"2026-01-01\",\"active\":true}";
                case "/api/admin/tolls/roads", "/api/admin/tolls/roads/{id}" ->
                        "{\"name\":\"Deneme\",\"roadRef\":\"O-1\",\"fullPriceTl\":1,\"lengthKm\":10,"
                                + "\"tariffDate\":\"2026-01-01\",\"active\":true}";
                case "/api/admin/fuel/prices" -> "{\"items\":[{\"fuelType\":\"petrol\",\"priceTl\":50}]}";
                case "/api/admin/users/{id}/role" -> "{\"role\":\"ADMIN\"}";
                case "/api/admin/settings" -> "{\"settings\":[{\"key\":\"max_route_stops\",\"value\":3}]}";
                default -> "{}";
            };
            performAs(user, request(HttpMethod.valueOf(parts[0]), parts[1].replaceAll("\\{\\w+}", "1"))
                    .contentType(MediaType.APPLICATION_JSON).content(body))
                    .andExpect(result -> assertEquals(403, result.getResponse().getStatus(), endpoint))
                    .andExpect(jsonPath("$.error").value("FORBIDDEN"));
        }
    }

    @Test
    @DisplayName("T12: ADMIN rol atayamaz (403)")
    void t12AdminCannotAssignRole() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();

        assignRole(admin, user.id(), "ADMIN")
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error").value("FORBIDDEN"));
        assertEquals("USER", roleOf(user.id()));
    }

    @ParameterizedTest
    @ValueSource(strings = {"ADMIN", "SUPER_ADMIN"})
    @DisplayName("T14: ADMIN başka ADMIN'i veya son SUPER_ADMIN'i engelleyemez, engelini kaldıramaz (403)")
    void t14AdminCannotBlockPeersOrSuperiors(String targetRole) throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser target = createUserWithRole(targetRole); // SUPER_ADMIN ise sistemdeki tek (son) SUPER_ADMIN'dir

        for (ResultActions result : List.of(block(admin, target.id()), unblock(admin, target.id()))) {
            result.andExpect(status().isForbidden()).andExpect(jsonPath("$.error").value("FORBIDDEN"));
        }
        assertEquals("active", statusOf(target.id()));
    }

    @Test
    @DisplayName("T14: ADMIN, son olmayan SUPER_ADMIN'i de engelleyemez (403)")
    void t14AdminCannotBlockSuperAdminWhenAnotherExists() throws Exception {
        createUserWithRole("SUPER_ADMIN");
        TestUser admin = createUserWithRole("ADMIN");
        TestUser target = createUserWithRole("SUPER_ADMIN");

        block(admin, target.id())
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error").value("FORBIDDEN"));
        assertEquals("active", statusOf(target.id()));
    }

    @Test
    @DisplayName("T15: son SUPER_ADMIN engellenemez, rolü değişemez, silinemez (409)")
    void t15LastSuperAdminIsProtected() throws Exception {
        TestUser superAdmin = createUserWithRole("SUPER_ADMIN");

        expectLastSuperAdmin(block(superAdmin, superAdmin.id()));
        expectLastSuperAdmin(assignRole(superAdmin, superAdmin.id(), "USER"));
        expectLastSuperAdmin(performAs(superAdmin, withJson(delete("/api/me"), Map.of("password", PASSWORD))));

        assertEquals("active", statusOf(superAdmin.id()));
        assertEquals("SUPER_ADMIN", roleOf(superAdmin.id()));
    }

    @Test
    @DisplayName("SUPER_ADMIN, son olmayan başka SUPER_ADMIN'i engelleyemez ve rolünü değiştiremez (403)")
    void superAdminCannotManageAnotherSuperAdmin() throws Exception {
        TestUser superAdmin = createUserWithRole("SUPER_ADMIN");
        TestUser other = createUserWithRole("SUPER_ADMIN");

        block(superAdmin, other.id()).andExpect(status().isForbidden());
        assignRole(superAdmin, other.id(), "USER").andExpect(status().isForbidden());
        assertEquals("SUPER_ADMIN", roleOf(other.id()));
    }

    @Test
    @DisplayName("T16: rol değişikliği sonraki ilk istekte geçerli")
    void t16RoleChangeIsEffectiveImmediately() throws Exception {
        TestUser superAdmin = createUserWithRole("SUPER_ADMIN");
        TestUser user = register();
        performAs(user, get("/api/admin/users")).andExpect(status().isForbidden()); // eski yetkiler önbellekte

        assignRole(superAdmin, user.id(), "ADMIN")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.role").value("ADMIN"));
        performAs(user, get("/api/admin/users")).andExpect(status().isOk());
        assertEquals(superAdmin.id(), jdbcTemplate.queryForObject(
                "SELECT assigned_by FROM user_roles WHERE user_id = ?", Long.class, user.id()));

        assignRole(superAdmin, user.id(), "USER")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.role").value("USER"));
        performAs(user, get("/api/admin/users")).andExpect(status().isForbidden());
    }

    @Test
    @DisplayName("Liste: q e-posta ve görünen adda harf duyarsız arar, joker karakterler düz metindir")
    void listSearchesEmailAndDisplayName() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser byName = register(uniqueEmail(), "Zeynep Kaya");
        TestUser byEmail = register("Isil.Test@example.com", "Başka Biri");

        list(admin, "q", "zeynep").andExpect(jsonPath("$.content[*].id", contains(byName.id().intValue())));
        list(admin, "q", "ISIL.TEST").andExpect(jsonPath("$.content[*].id", contains(byEmail.id().intValue())));
        list(admin, "q", "%").andExpect(jsonPath("$.totalElements").value(0));
        list(admin, "q", "_").andExpect(jsonPath("$.totalElements").value(0));
    }

    @Test
    @DisplayName("Liste: status=blocked yalnızca engellileri döner")
    void listFiltersByStatus() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser blocked = register();
        block(admin, blocked.id()).andExpect(status().isOk());

        list(admin, "status", "blocked")
                .andExpect(jsonPath("$.totalElements").value(1))
                .andExpect(jsonPath("$.content[0].id").value(blocked.id()))
                .andExpect(jsonPath("$.content[0].status").value("blocked"));
        list(admin, "status", "active").andExpect(jsonPath("$.content[*].id", contains(admin.id().intValue())));
    }

    @Test
    @DisplayName("Liste: en yeni önce, eşit tarihte büyük id önce; sayfalama")
    void listIsSortedAndPaged() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser second = register();
        TestUser third = register();
        TestUser oldest = register();
        jdbcTemplate.update("UPDATE users SET created_at = TIMESTAMP '2026-01-02 00:00:00'");
        jdbcTemplate.update("UPDATE users SET created_at = TIMESTAMP '2026-01-01 00:00:00' WHERE id = ?", oldest.id());

        performAs(admin, get("/api/admin/users"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.page").value(0))
                .andExpect(jsonPath("$.size").value(20))
                .andExpect(jsonPath("$.totalPages").value(1))
                .andExpect(jsonPath("$.content[*].id", contains(third.id().intValue(), second.id().intValue(),
                        admin.id().intValue(), oldest.id().intValue())));
        performAs(admin, get("/api/admin/users").param("page", "1").param("size", "3"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalElements").value(4))
                .andExpect(jsonPath("$.totalPages").value(2))
                .andExpect(jsonPath("$.content[*].id", contains(oldest.id().intValue())));
    }

    @ParameterizedTest
    @ValueSource(strings = {"size=101", "size=0", "page=-1", "status=silinmis"})
    @DisplayName("Liste: geçersiz parametre 400")
    void listRejectsInvalidParameters(String query) throws Exception {
        TestUser admin = createUserWithRole("ADMIN");

        performAs(admin, get("/api/admin/users?" + query))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
    }

    @Test
    @DisplayName("Detay: araç sayısını içerir, parola özetini içermez; olmayan id 404")
    void detailContainsVehicleCount() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        TestUser user = register();
        addVehicle(user);

        performAs(admin, get("/api/admin/users/" + user.id()))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.email").value(user.email()))
                .andExpect(jsonPath("$.role").value("USER"))
                .andExpect(jsonPath("$.vehicleCount").value(1))
                .andExpect(jsonPath("$.passwordHash").doesNotExist());
        performAs(admin, get("/api/admin/users/999999"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"));
    }

    @Test
    @DisplayName("Olmayan id: engelleme, engel kaldırma ve rol atama 404")
    void changingUnknownUserReturns404() throws Exception {
        TestUser superAdmin = createUserWithRole("SUPER_ADMIN");

        block(superAdmin, 999999L).andExpect(status().isNotFound());
        unblock(superAdmin, 999999L).andExpect(status().isNotFound());
        assignRole(superAdmin, 999999L, "ADMIN").andExpect(status().isNotFound());
    }

    @Test
    @DisplayName("Engelleme ve rol atamanın tekrarı 200, kayıt değişmez")
    void repeatedOperationsAreNoOps() throws Exception {
        TestUser superAdmin = createUserWithRole("SUPER_ADMIN");
        TestUser user = register();
        block(superAdmin, user.id()).andExpect(status().isOk());
        assignRole(superAdmin, user.id(), "ADMIN").andExpect(status().isOk());
        String updatedAt = updatedAtOf(user.id());

        block(superAdmin, user.id()).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("blocked"));
        assignRole(superAdmin, user.id(), "ADMIN")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.role").value("ADMIN"));

        assertEquals(updatedAt, updatedAtOf(user.id()));
    }

    @Test
    @DisplayName("Kendini engelleme ve kendi rolünü değiştirme 403")
    void cannotManageSelf() throws Exception {
        TestUser admin = createUserWithRole("ADMIN");
        createUserWithRole("SUPER_ADMIN");
        TestUser superAdmin = createUserWithRole("SUPER_ADMIN"); // iki tane: son SUPER_ADMIN kuralı devreye girmesin

        block(admin, admin.id()).andExpect(status().isForbidden());
        block(superAdmin, superAdmin.id()).andExpect(status().isForbidden());
        assignRole(superAdmin, superAdmin.id(), "USER").andExpect(status().isForbidden());
    }

    @Test
    @DisplayName("Gövdede SUPER_ADMIN rolü 400")
    void superAdminRoleCannotBeAssigned() throws Exception {
        TestUser superAdmin = createUserWithRole("SUPER_ADMIN");
        TestUser user = register();

        assignRole(superAdmin, user.id(), "SUPER_ADMIN")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
        assertEquals("USER", roleOf(user.id()));
    }

    private Set<String> registeredAdminEndpoints() {
        Set<String> endpoints = new TreeSet<>();
        for (RequestMappingInfo info : requestMappingHandlerMapping.getHandlerMethods().keySet()) {
            for (String path : info.getPatternValues()) {
                if (path.startsWith("/api/admin")) {
                    for (RequestMethod method : info.getMethodsCondition().getMethods()) {
                        endpoints.add(method + " " + path);
                    }
                }
            }
        }
        return endpoints;
    }

    private void expectLastSuperAdmin(ResultActions result) throws Exception {
        result.andExpect(status().isConflict()).andExpect(jsonPath("$.error").value("LAST_SUPER_ADMIN"));
    }

    private ResultActions list(TestUser actor, String parameter, String value) throws Exception {
        return performAs(actor, get("/api/admin/users").param(parameter, value)).andExpect(status().isOk());
    }

    private ResultActions block(TestUser actor, Long id) throws Exception {
        return performAs(actor, put("/api/admin/users/" + id + "/block"));
    }

    private ResultActions unblock(TestUser actor, Long id) throws Exception {
        return performAs(actor, put("/api/admin/users/" + id + "/unblock"));
    }

    private ResultActions assignRole(TestUser actor, Long id, String role) throws Exception {
        return performAs(actor, withJson(put("/api/admin/users/" + id + "/role"), Map.of("role", role)));
    }

    private String roleOf(Long userId) {
        return jdbcTemplate.queryForObject(
                "SELECT r.code FROM user_roles ur JOIN roles r ON r.id = ur.role_id WHERE ur.user_id = ?",
                String.class, userId);
    }

    private String statusOf(Long userId) {
        return jdbcTemplate.queryForObject("SELECT status FROM users WHERE id = ?", String.class, userId);
    }

    private String updatedAtOf(Long userId) {
        return jdbcTemplate.queryForObject("SELECT updated_at::text FROM users WHERE id = ?", String.class, userId);
    }
}
