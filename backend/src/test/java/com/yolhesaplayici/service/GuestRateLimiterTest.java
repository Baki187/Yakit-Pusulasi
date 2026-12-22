package com.yolhesaplayici.service;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockFilterChain;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.core.context.SecurityContextHolder;

import java.time.Duration;
import java.util.concurrent.atomic.AtomicLong;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

class GuestRateLimiterTest {

    private static final int LIMIT = 30;

    private final AtomicLong nanos = new AtomicLong();
    private GuestRateLimiter limiter;
    private MockFilterChain lastChain;

    @BeforeEach
    void setUp() {
        limiter = new GuestRateLimiter(LIMIT, request -> request.getRequestURI().startsWith("/api/geocode/"),
                new ClientIpResolver(0), new ObjectMapper(), nanos::get);
        authenticate(new AnonymousAuthenticationToken("anahtar", "guest",
                AuthorityUtils.createAuthorityList("CALC_RUN")));
    }

    @AfterEach
    void clearSecurityContext() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void thirtyFirstGuestRequestIsRejectedWithStandardJson() throws Exception {
        send(LIMIT, "10.0.0.1");
        assertNotNull(lastChain.getRequest());

        MockHttpServletResponse response = send("/api/geocode/search", "10.0.0.1");
        assertEquals(429, response.getStatus());
        assertNull(lastChain.getRequest()); // istek controller'a ulaşmaz
        assertTrue(response.getContentAsString().contains("\"error\":\"TOO_MANY_REQUESTS\""));
        assertEquals(200, send("/api/geocode/search", "10.0.0.2").getStatus()); // başka IP etkilenmez
    }

    @Test
    void windowStartsAtFirstRequestAndIsNotExtended() throws Exception {
        send(1, "10.0.0.1");
        nanos.addAndGet(Duration.ofSeconds(50).toNanos());
        send(LIMIT - 1, "10.0.0.1");
        assertEquals(429, send("/api/geocode/search", "10.0.0.1").getStatus());

        nanos.addAndGet(Duration.ofSeconds(11).toNanos());
        assertEquals(200, send("/api/geocode/search", "10.0.0.1").getStatus());
    }

    @Test
    void signedInUserAndOtherPathsAreNotLimited() throws Exception {
        for (int i = 0; i <= LIMIT; i++) {
            assertEquals(200, send("/api/vehicles/brands", "10.0.0.1").getStatus());
        }
        authenticate(UsernamePasswordAuthenticationToken.authenticated("kullanici", null,
                AuthorityUtils.createAuthorityList("CALC_RUN")));
        send(LIMIT + 1, "10.0.0.1");
    }

    private void send(int count, String ip) throws Exception {
        for (int i = 0; i < count; i++) {
            assertEquals(200, send("/api/geocode/search", ip).getStatus());
        }
    }

    private MockHttpServletResponse send(String path, String ip) throws Exception {
        MockHttpServletRequest request = new MockHttpServletRequest("GET", path);
        request.setRemoteAddr(ip);
        MockHttpServletResponse response = new MockHttpServletResponse();
        lastChain = new MockFilterChain();
        limiter.doFilter(request, response, lastChain);
        return response;
    }

    private static void authenticate(Authentication authentication) {
        SecurityContextHolder.getContext().setAuthentication(authentication);
    }
}
