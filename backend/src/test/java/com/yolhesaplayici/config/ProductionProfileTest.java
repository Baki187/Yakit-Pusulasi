package com.yolhesaplayici.config;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.ConfigDataApplicationContextInitializer;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;
import org.springframework.core.env.Environment;
import org.springframework.mock.web.MockFilterChain;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.web.filter.CorsFilter;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;

/** application-prod.properties gerçekten yüklenir; veritabanı gerekmez. */
class ProductionProfileTest {

    private static final String ORIGIN = "https://ornek.com";

    private final ApplicationContextRunner production = new ApplicationContextRunner()
            .withInitializer(new ConfigDataApplicationContextInitializer())
            .withPropertyValues("spring.profiles.active=prod")
            .withUserConfiguration(CorsConfig.class);

    @Test
    void poolIsSmallAndEmptiesWhenIdle() {
        production.run(context -> {
            Environment environment = context.getEnvironment();
            assertEquals("5", environment.getProperty("spring.datasource.hikari.maximum-pool-size"));
            assertEquals("0", environment.getProperty("spring.datasource.hikari.minimum-idle"));
            assertEquals("120000", environment.getProperty("spring.datasource.hikari.idle-timeout"));
            assertEquals("30000", environment.getProperty("spring.datasource.hikari.connection-timeout"));
        });
    }

    @Test
    void noOriginIsAllowedUnlessConfigured() {
        production.run(context -> {
            MockHttpServletResponse response = crossOriginRequest(context.getBean(CorsFilter.class));
            assertEquals(403, response.getStatus());
            assertNull(response.getHeader("Access-Control-Allow-Origin"));
        });
        production.withPropertyValues("CORS_ORIGINS=https://baska.com," + ORIGIN).run(context -> {
            MockHttpServletResponse response = crossOriginRequest(context.getBean(CorsFilter.class));
            assertEquals(200, response.getStatus());
            assertNotNull(response.getHeader("Access-Control-Allow-Origin"));
        });
    }

    private static MockHttpServletResponse crossOriginRequest(CorsFilter filter) throws Exception {
        MockHttpServletRequest request = new MockHttpServletRequest("GET", "/api/health/live");
        request.addHeader("Origin", ORIGIN);
        MockHttpServletResponse response = new MockHttpServletResponse();
        filter.doFilter(request, response, new MockFilterChain());
        return response;
    }
}
