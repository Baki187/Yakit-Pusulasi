package com.yolhesaplayici.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.NullSource;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.mock.web.MockFilterChain;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.security.core.context.SecurityContextHolder;

import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;

class MaintenanceTokenFilterTest {

    private static final String TOKEN = UUID.randomUUID().toString();

    private final ObjectMapper objectMapper = new ObjectMapper().registerModule(new JavaTimeModule());
    private final MockHttpServletResponse response = new MockHttpServletResponse();
    private final MockFilterChain chain = new MockFilterChain();

    @Test
    void correctTokenPassesWithoutGrantingAuthority() throws Exception {
        filter(TOKEN, TOKEN);

        assertNotNull(chain.getRequest());
        assertEquals(200, response.getStatus());
        assertNull(SecurityContextHolder.getContext().getAuthentication());
    }

    @ParameterizedTest
    @NullSource
    @ValueSource(strings = {"", " ", "yanlis"})
    void missingOrWrongTokenIsRejected(String sent) throws Exception {
        filter(TOKEN, sent);
        assertRejected();
    }

    @Test
    void tokenPrefixIsRejected() throws Exception {
        filter(TOKEN, TOKEN.substring(0, TOKEN.length() - 1));
        assertRejected();
    }

    @ParameterizedTest
    @NullSource
    @ValueSource(strings = {"", " "})
    void undefinedTokenClosesEndpoint(String configured) throws Exception {
        filter(configured, configured); // boş başlık, boş ayarla eşleşmiş sayılmaz
        assertRejected();
    }

    private void filter(String configured, String sent) throws Exception {
        MockHttpServletRequest request = new MockHttpServletRequest("POST", "/api/internal/maintenance/cleanup");
        if (sent != null) {
            request.addHeader(MaintenanceTokenFilter.HEADER, sent);
        }
        new MaintenanceTokenFilter(configured, objectMapper).doFilter(request, response, chain);
    }

    private void assertRejected() throws Exception {
        assertNull(chain.getRequest(), "İstek controller'a ulaştı");
        assertEquals(401, response.getStatus());
        assertEquals("UNAUTHORIZED", objectMapper.readTree(response.getContentAsString()).get("error").asText());
        assertFalse(response.getContentAsString().contains(TOKEN));
    }
}
