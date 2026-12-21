package com.yolhesaplayici.config;

import org.junit.jupiter.api.Test;
import org.springframework.boot.SpringApplication;
import org.springframework.mock.env.MockEnvironment;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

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
        MockEnvironment environment = new MockEnvironment()
                .withProperty("DB_URL", "x")
                .withProperty("DB_USERNAME", "x")
                .withProperty("DB_PASSWORD", "x")
                .withProperty("JWT_SECRET", "x");

        assertDoesNotThrow(() -> check.postProcessEnvironment(environment, application));
    }
}
