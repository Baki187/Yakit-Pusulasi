package com.yolhesaplayici.config;

import org.junit.jupiter.api.Test;
import org.springframework.boot.SpringApplication;
import org.springframework.mock.env.MockEnvironment;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class RequiredEnvironmentCheckTest {

    private final RequiredEnvironmentCheck check = new RequiredEnvironmentCheck();
    private final SpringApplication application = new SpringApplication();

    @Test
    void throwsWithAllMissingNames() {
        IllegalStateException ex = assertThrows(IllegalStateException.class,
                () -> check.postProcessEnvironment(new MockEnvironment(), application));

        assertEquals("Zorunlu ortam değişkenleri tanımlı değil: DB_URL, DB_USERNAME, DB_PASSWORD, JWT_SECRET. "
                + "Yerel çalıştırma adımları için backend/README.md dosyasına bakın.", ex.getMessage());
    }

    @Test
    void passesWhenAllDefined() {
        assertDoesNotThrow(() -> check.postProcessEnvironment(allRequired(), application));
    }

    @Test
    void productionAlsoRequiresMaintenanceToken() {
        MockEnvironment undefined = allRequired();
        undefined.setActiveProfiles("prod");
        MockEnvironment blank = allRequired().withProperty("MAINTENANCE_TOKEN", " ");
        blank.setActiveProfiles("prod");

        for (MockEnvironment environment : List.of(undefined, blank)) {
            IllegalStateException ex = assertThrows(IllegalStateException.class,
                    () -> check.postProcessEnvironment(environment, application));
            assertTrue(ex.getMessage().startsWith("Zorunlu ortam değişkenleri tanımlı değil: MAINTENANCE_TOKEN."));
        }
    }

    @Test
    void productionPassesWithMaintenanceToken() {
        MockEnvironment environment = allRequired().withProperty("MAINTENANCE_TOKEN", "x");
        environment.setActiveProfiles("prod");

        assertDoesNotThrow(() -> check.postProcessEnvironment(environment, application));
    }

    private static MockEnvironment allRequired() {
        return new MockEnvironment()
                .withProperty("DB_URL", "x")
                .withProperty("DB_USERNAME", "x")
                .withProperty("DB_PASSWORD", "x")
                .withProperty("JWT_SECRET", "x");
    }
}
