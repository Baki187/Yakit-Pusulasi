package com.yolhesaplayici.it;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.yolhesaplayici.security.JwtService;
import com.yolhesaplayici.security.PermissionCache;
import com.yolhesaplayici.service.CalculationEngineService;
import com.yolhesaplayici.service.FuelPriceService;
import com.yolhesaplayici.service.GeocodingService;
import com.yolhesaplayici.service.OsrmService;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.Map;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * Gerçek güvenlik zinciri ve test veritabanıyla çalışan testlerin tabanı ({@code mvn verify -Pit}).
 * Her testten önce tüm kullanıcılar silinir; bu yüzden yalnızca adı "_test" ile biten veritabanında çalışır.
 */
@SpringBootTest
@AutoConfigureMockMvc
abstract class AbstractIntegrationTest {

    static final String PASSWORD = "ornekParola1";
    static final String WRONG_PASSWORD = "yanlisParola1";

    /** Testlerin kataloğa eklediği markalar bu önekle başlar; her testten önce silinir. */
    static final String TEST_BRAND_PREFIX = "IT-";

    private static final String TEST_DATABASE_SUFFIX = "_test";
    private static final String WRONG_DATABASE_MESSAGE =
            "TEST_DB_URL bir test veritabanını (adı _test ile biten) göstermeli";

    // Ağ çağrısı yapan servisler; tüm sınıflar aynı Spring bağlamını paylaşsın diye yalnızca burada tanımlanır
    @MockBean
    OsrmService osrmService;
    @MockBean
    GeocodingService geocodingService;
    @MockBean
    CalculationEngineService calculationEngineService;
    @MockBean
    FuelPriceService fuelPriceService;

    @Autowired
    MockMvc mockMvc;
    @Autowired
    ObjectMapper objectMapper;
    @Autowired
    JdbcTemplate jdbcTemplate;
    @Autowired
    PermissionCache permissionCache;

    @Value("${jwt.secret}")
    private String jwtSecret;

    /** Kayıtlı bir test kullanıcısı ve kayıtta verilen token çifti */
    record TestUser(Long id, String email, String accessToken, String refreshToken) {
    }

    /** Spring bağlamı (ve Flyway) başlamadan önce çalışır. */
    @BeforeAll
    static void requireTestDatabase() {
        String url = System.getProperty("DB_URL", "");
        String database = url.split("\\?", 2)[0];
        if (url.startsWith("${env.") || !database.endsWith(TEST_DATABASE_SUFFIX)) {
            throw new IllegalStateException(WRONG_DATABASE_MESSAGE);
        }
    }

    @BeforeEach
    void cleanDatabase() {
        // Bağlantı adresi başka bir ayarla ezilmiş olabilir; silmeden önce gerçekten bağlanılan yer denetlenir
        String database = jdbcTemplate.queryForObject("SELECT current_database()", String.class);
        if (database == null || !database.endsWith(TEST_DATABASE_SUFFIX)) {
            throw new IllegalStateException(WRONG_DATABASE_MESSAGE);
        }
        jdbcTemplate.execute("TRUNCATE users RESTART IDENTITY CASCADE");
        jdbcTemplate.update("DELETE FROM brands WHERE name LIKE ?", TEST_BRAND_PREFIX + "%");
        permissionCache.evictAll();
    }

    /** Her test kendi e-postasını kullanır; bellekteki giriş kilidi testler arasında taşmaz. */
    static String uniqueEmail() {
        return "kullanici-" + UUID.randomUUID() + "@example.com";
    }

    TestUser register() throws Exception {
        return register(uniqueEmail(), "Test Kullanıcısı");
    }

    TestUser register(String email, String displayName) throws Exception {
        JsonNode body = json(postJson("/api/auth/register",
                Map.of("email", email, "password", PASSWORD, "displayName", displayName))
                .andExpect(status().isCreated()));
        return new TestUser(body.at("/user/id").asLong(), email,
                body.get("accessToken").asText(), body.get("refreshToken").asText());
    }

    /** Uygulamada SUPER_ADMIN atayan bir yol yoktur; rol burada doğrudan veritabanına yazılır. */
    TestUser createUserWithRole(String roleCode) throws Exception {
        TestUser user = register();
        int updated = jdbcTemplate.update(
                "UPDATE user_roles SET role_id = (SELECT id FROM roles WHERE code = ?) WHERE user_id = ?",
                roleCode, user.id());
        assertEquals(1, updated);
        permissionCache.evict(user.id());
        return user;
    }

    ResultActions login(String email, String password) throws Exception {
        return postJson("/api/auth/login", Map.of("email", email, "password", password));
    }

    ResultActions refresh(String refreshToken) throws Exception {
        return postJson("/api/auth/refresh", Map.of("refreshToken", refreshToken));
    }

    ResultActions postJson(String path, Object body) throws Exception {
        return mockMvc.perform(withJson(post(path), body));
    }

    /** İsteği kullanıcının erişim token'ıyla gönderir. */
    ResultActions performAs(TestUser user, MockHttpServletRequestBuilder request) throws Exception {
        return mockMvc.perform(request.header(HttpHeaders.AUTHORIZATION, bearer(user.accessToken())));
    }

    MockHttpServletRequestBuilder withJson(MockHttpServletRequestBuilder request, Object body) throws Exception {
        return request.contentType(MediaType.APPLICATION_JSON).content(objectMapper.writeValueAsString(body));
    }

    JsonNode json(ResultActions result) throws Exception {
        return objectMapper.readTree(result.andReturn().getResponse().getContentAsString(StandardCharsets.UTF_8));
    }

    static String bearer(String accessToken) {
        return "Bearer " + accessToken;
    }

    /** Doğru anahtarla imzalanmış, bir saat önce üretilmiş (süresi dolmuş) erişim token'ı */
    String expiredAccessToken(Long userId) {
        Clock past = Clock.fixed(Instant.now().minus(Duration.ofHours(1)), ZoneOffset.UTC);
        return new JwtService(jwtSecret, 15, past).generateAccessToken(userId);
    }

    long countRows(String table, String userColumn, Long userId) {
        Long count = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM " + table + " WHERE " + userColumn + " = ?", Long.class, userId);
        return count == null ? 0 : count;
    }

    Long anyTrimId(String engineFuelType) {
        return jdbcTemplate.queryForObject(
                "SELECT MIN(id) FROM trims WHERE engine_fuel_type = ?", Long.class, engineFuelType);
    }

    /** Kullanıcıya dizel bir araç ekler ve araç id'sini döndürür. */
    long addVehicle(TestUser user) throws Exception {
        return json(performAs(user, withJson(post("/api/me/vehicles"),
                Map.of("trimId", anyTrimId("diesel"), "activeFuelType", "diesel", "nickname", "Araç")))
                .andExpect(status().isCreated())).get("id").asLong();
    }
}
