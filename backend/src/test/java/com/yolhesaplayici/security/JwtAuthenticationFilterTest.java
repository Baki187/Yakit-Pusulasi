package com.yolhesaplayici.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.mock.web.MockFilterChain;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.util.matcher.AntPathRequestMatcher;

import java.time.Clock;
import java.time.Duration;
import java.util.Optional;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertInstanceOf;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class JwtAuthenticationFilterTest {

    private static final Long USER_ID = 7L;
    private static final String SECRET = "x".repeat(32);
    private static final String SECRET_DETAIL = "ic-ayrinti-sizmamali";
    private static final String PROTECTED_PATH = "/api/me/vehicles";

    @Mock
    private PermissionCache permissionCache;

    private final ObjectMapper objectMapper = new ObjectMapper();
    private final JwtService jwtService = new JwtService(SECRET, 15, Clock.systemUTC());
    private final MockHttpServletResponse response = new MockHttpServletResponse();
    private final MockFilterChain chain = new MockFilterChain();
    private JwtAuthenticationFilter filter;

    @BeforeEach
    void setUp() {
        filter = new JwtAuthenticationFilter(jwtService, permissionCache,
                new RestAuthenticationEntryPoint(objectMapper), objectMapper,
                AntPathRequestMatcher.antMatcher("/api/auth/**"),
                AntPathRequestMatcher.antMatcher("/api/health"));
    }

    @AfterEach
    void clearSecurityContext() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void requestWithoutHeaderGetsGuestPermissions() throws Exception {
        when(permissionCache.guestPermissions()).thenReturn(Set.of("CATALOG_READ", "CALC_RUN"));

        filter.doFilter(request("/api/vehicles/brands", null), response, chain);

        Authentication authentication = currentAuthentication();
        assertInstanceOf(AnonymousAuthenticationToken.class, authentication);
        assertEquals("guest", authentication.getPrincipal());
        assertEquals(Set.of("CATALOG_READ", "CALC_RUN"),
                AuthorityUtils.authorityListToSet(authentication.getAuthorities()));
        assertChainContinued();
    }

    @Test
    void validTokenSetsAuthenticatedUser() throws Exception {
        when(permissionCache.find(USER_ID)).thenReturn(Optional.of(access(false)));

        filter.doFilter(request(PROTECTED_PATH, bearer(validToken())), response, chain);

        Authentication authentication = currentAuthentication();
        assertEquals(USER_ID, assertInstanceOf(AuthenticatedUser.class, authentication.getPrincipal()).id());
        assertEquals(Set.of("VEHICLE_OWN_MANAGE"),
                AuthorityUtils.authorityListToSet(authentication.getAuthorities()));
        assertChainContinued();
    }

    @Test
    void expiredTokenReturns401() throws Exception {
        filter.doFilter(request(PROTECTED_PATH, bearer(expiredToken())), response, chain);

        assertRejected(401, "TOKEN_EXPIRED");
    }

    @Test
    void nonBearerHeaderReturns401() throws Exception {
        filter.doFilter(request(PROTECTED_PATH, "Basic abc"), response, chain);

        assertRejected(401, "UNAUTHORIZED");
    }

    @Test
    void tokenOfDeletedUserReturns401() throws Exception {
        when(permissionCache.find(USER_ID)).thenReturn(Optional.empty());

        filter.doFilter(request(PROTECTED_PATH, bearer(validToken())), response, chain);

        assertRejected(401, "UNAUTHORIZED");
    }

    @Test
    void authPathIsNotTouchedEvenWithExpiredToken() throws Exception {
        filter.doFilter(request("/api/auth/refresh", bearer(expiredToken())), response, chain);

        assertChainContinued();
        assertNull(currentAuthentication());
        verifyNoInteractions(permissionCache);
    }

    @Test
    void healthCheckDoesNotLoadGuestPermissions() throws Exception {
        filter.doFilter(request("/api/health", null), response, chain);

        assertChainContinued();
        verifyNoInteractions(permissionCache);
    }

    @Test
    void blockedUserReturns403() throws Exception {
        when(permissionCache.find(USER_ID)).thenReturn(Optional.of(access(true)));

        filter.doFilter(request(PROTECTED_PATH, bearer(validToken())), response, chain);

        assertRejected(403, "ACCOUNT_BLOCKED");
    }

    @Test
    void cacheFailureReturns500WithoutDetailsForUser() throws Exception {
        when(permissionCache.find(USER_ID)).thenThrow(new IllegalStateException(SECRET_DETAIL));

        filter.doFilter(request(PROTECTED_PATH, bearer(validToken())), response, chain);

        assertRejected(500, "INTERNAL_ERROR");
        assertFalse(response.getContentAsString().contains(SECRET_DETAIL));
    }

    @Test
    void cacheFailureReturns500WithoutDetailsForGuest() throws Exception {
        when(permissionCache.guestPermissions()).thenThrow(new IllegalStateException(SECRET_DETAIL));

        filter.doFilter(request("/api/vehicles/brands", null), response, chain);

        assertRejected(500, "INTERNAL_ERROR");
        assertFalse(response.getContentAsString().contains(SECRET_DETAIL));
    }

    private void assertChainContinued() {
        assertNotNull(chain.getRequest(), "Zincir sürdürülmeliydi");
        assertEquals(200, response.getStatus());
    }

    private void assertRejected(int status, String error) throws Exception {
        assertNull(chain.getRequest(), "Zincir durmalıydı");
        assertNull(currentAuthentication());
        assertEquals(status, response.getStatus());
        assertEquals(error, objectMapper.readTree(response.getContentAsString()).get("error").asText());
    }

    private static Authentication currentAuthentication() {
        return SecurityContextHolder.getContext().getAuthentication();
    }

    private static MockHttpServletRequest request(String path, String authorization) {
        MockHttpServletRequest request = new MockHttpServletRequest("GET", path);
        request.setServletPath(path);
        if (authorization != null) {
            request.addHeader("Authorization", authorization);
        }
        return request;
    }

    private String validToken() {
        return jwtService.generateAccessToken(USER_ID);
    }

    private static String expiredToken() {
        Clock past = Clock.offset(Clock.systemUTC(), Duration.ofHours(-1));
        return new JwtService(SECRET, 15, past).generateAccessToken(USER_ID);
    }

    private static String bearer(String token) {
        return "Bearer " + token;
    }

    private static UserAccess access(boolean blocked) {
        return new UserAccess(USER_ID, "ali@example.com", "Ali", blocked, "USER", Set.of("VEHICLE_OWN_MANAGE"));
    }
}
