package com.yolhesaplayici.exception;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.authentication.AuthenticationCredentialsNotFoundException;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.not;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class GlobalExceptionHandlerTest {

    private static final String SECRET_DETAIL = "ic-ayrinti-sizmamali";

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        mockMvc = MockMvcBuilders.standaloneSetup(new ThrowingController())
                .setControllerAdvice(new GlobalExceptionHandler())
                .build();
    }

    @AfterEach
    void clearSecurityContext() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void resourceNotFoundReturns404() throws Exception {
        mockMvc.perform(get("/not-found"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"))
                .andExpect(jsonPath("$.message").value("Araç bulunamadı"))
                .andExpect(jsonPath("$.timestamp").isNotEmpty())
                .andExpect(jsonPath("$.fields").doesNotHaveJsonPath());
    }

    @Test
    void illegalArgumentReturns400() throws Exception {
        mockMvc.perform(get("/illegal-argument"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"))
                .andExpect(jsonPath("$.message").value("Geçersiz değer"))
                .andExpect(jsonPath("$.fields").doesNotHaveJsonPath());
    }

    @Test
    void validationErrorReturns400WithFieldMessage() throws Exception {
        mockMvc.perform(post("/validated").contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"))
                .andExpect(jsonPath("$.message").value("name: Ad boş olamaz"))
                .andExpect(jsonPath("$.fields.length()").value(1))
                .andExpect(jsonPath("$.fields[0]").value("name"));
    }

    @Test
    void malformedJsonReturns400() throws Exception {
        mockMvc.perform(post("/validated").contentType(MediaType.APPLICATION_JSON).content("{bozuk"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"))
                .andExpect(jsonPath("$.message").value("İstek gövdesi okunamadı"))
                .andExpect(jsonPath("$.fields").doesNotHaveJsonPath());
    }

    @Test
    void wrongMethodReturns405() throws Exception {
        mockMvc.perform(post("/not-found"))
                .andExpect(status().isMethodNotAllowed())
                .andExpect(jsonPath("$.error").value("METHOD_NOT_ALLOWED"))
                .andExpect(jsonPath("$.fields").doesNotHaveJsonPath());
    }

    @Test
    void missingParameterReturns400() throws Exception {
        mockMvc.perform(get("/with-param"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"))
                .andExpect(jsonPath("$.message").value("Geçersiz veya eksik istek parametresi"))
                .andExpect(jsonPath("$.fields").doesNotHaveJsonPath());
    }

    @Test
    void wrongParameterTypeReturns400() throws Exception {
        mockMvc.perform(get("/with-param").param("id", "abc"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"))
                .andExpect(jsonPath("$.message").value("Geçersiz veya eksik istek parametresi"));
    }

    @Test
    void unsupportedMediaTypeReturns415() throws Exception {
        mockMvc.perform(post("/validated").contentType(MediaType.TEXT_PLAIN).content("x"))
                .andExpect(status().isUnsupportedMediaType())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"));
    }

    @Test
    void responseStatus404KeepsStatus() throws Exception {
        mockMvc.perform(get("/response-status/404"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("RESOURCE_NOT_FOUND"))
                .andExpect(jsonPath("$.message").value(SECRET_DETAIL))
                .andExpect(jsonPath("$.fields").doesNotHaveJsonPath());
    }

    @Test
    void responseStatus422KeepsStatus() throws Exception {
        mockMvc.perform(get("/response-status/422"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"))
                .andExpect(jsonPath("$.message").value(SECRET_DETAIL));
    }

    @Test
    void responseStatus5xxKeepsStatusButHidesReason() throws Exception {
        mockMvc.perform(get("/response-status/503"))
                .andExpect(status().isServiceUnavailable())
                .andExpect(jsonPath("$.error").value("INTERNAL_ERROR"))
                .andExpect(content().string(not(containsString(SECRET_DETAIL))));
    }

    @Test
    void unexpectedExceptionReturns500WithoutDetails() throws Exception {
        mockMvc.perform(get("/unexpected"))
                .andExpect(status().isInternalServerError())
                .andExpect(jsonPath("$.error").value("INTERNAL_ERROR"))
                .andExpect(jsonPath("$.message").value("Beklenmeyen bir hata oluştu"))
                .andExpect(jsonPath("$.fields").doesNotHaveJsonPath())
                .andExpect(content().string(not(containsString(SECRET_DETAIL))));
    }

    @Test
    void invalidCredentialsReturns401() throws Exception {
        mockMvc.perform(get("/invalid-credentials"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("INVALID_CREDENTIALS"));
    }

    @Test
    void refreshTokenInvalidReturns401() throws Exception {
        mockMvc.perform(get("/refresh-token-invalid"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("REFRESH_TOKEN_INVALID"));
    }

    @Test
    void accountBlockedReturns403() throws Exception {
        mockMvc.perform(get("/account-blocked"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error").value("ACCOUNT_BLOCKED"));
    }

    @Test
    void emailAlreadyExistsReturns409() throws Exception {
        mockMvc.perform(get("/email-already-exists"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("EMAIL_ALREADY_EXISTS"));
    }

    @Test
    void lastSuperAdminReturns409() throws Exception {
        mockMvc.perform(get("/last-super-admin"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("LAST_SUPER_ADMIN"))
                .andExpect(jsonPath("$.message")
                        .value("Sistemdeki son sistem sahibi hesabı üzerinde bu işlem yapılamaz"));
    }

    @Test
    void suggestionLimitReturns409() throws Exception {
        mockMvc.perform(get("/suggestion-limit"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("SUGGESTION_LIMIT_REACHED"))
                .andExpect(jsonPath("$.message").value("En fazla 5 bekleyen öneriniz olabilir."));
    }

    @Test
    void suggestionAlreadyReviewedReturns409() throws Exception {
        mockMvc.perform(get("/suggestion-already-reviewed"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("SUGGESTION_ALREADY_REVIEWED"))
                .andExpect(jsonPath("$.message").value("Bu öneri zaten incelenmiş."));
    }

    @Test
    void catalogDuplicateReturns409() throws Exception {
        mockMvc.perform(get("/catalog-duplicate"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("CATALOG_DUPLICATE"))
                .andExpect(jsonPath("$.message").value("Bu adla bir kayıt zaten var."));
    }

    @Test
    void catalogInUseReturns409() throws Exception {
        mockMvc.perform(get("/catalog-in-use"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("CATALOG_IN_USE"))
                .andExpect(jsonPath("$.message").value("Bu kayıt kullanıcı araçlarında kullanıldığı için silinemez."));
    }

    @Test
    void tollNameExistsReturns409() throws Exception {
        mockMvc.perform(get("/toll-name-exists"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("TOLL_NAME_EXISTS"))
                .andExpect(jsonPath("$.message").value("Bu adla bir tarife zaten var."));
    }

    @Test
    void routeNameExistsReturns409() throws Exception {
        mockMvc.perform(get("/route-name-exists"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("ROUTE_NAME_EXISTS"))
                .andExpect(jsonPath("$.message").value("Bu adla kayıtlı bir rotanız var."));
    }

    @Test
    void routeLimitReturns409() throws Exception {
        mockMvc.perform(get("/route-limit"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("ROUTE_LIMIT_REACHED"))
                .andExpect(jsonPath("$.message").value("En fazla 50 rota kaydedilebilir."));
    }

    @Test
    void routeVehicleMissingReturns409() throws Exception {
        mockMvc.perform(get("/route-vehicle-missing"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("ROUTE_VEHICLE_MISSING"))
                .andExpect(jsonPath("$.message").value("Bu rotanın aracı yok; hesaplamak için bir araç seçin."));
    }

    @Test
    void realConsumptionUnavailableReturns409() throws Exception {
        mockMvc.perform(get("/real-consumption-unavailable"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("REAL_CONSUMPTION_UNAVAILABLE"))
                .andExpect(jsonPath("$.message").value("Gerçek tüketim için yeterli \"depo doldu\" kaydı yok."));
    }

    @Test
    void invalidFieldReturns400WithFieldName() throws Exception {
        mockMvc.perform(get("/invalid-field"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"))
                .andExpect(jsonPath("$.message").value("Kilometre geçersiz"))
                .andExpect(jsonPath("$.fields.length()").value(1))
                .andExpect(jsonPath("$.fields[0]").value("odometerKm"));
    }

    @Test
    void wrongPasswordReturns400WithFieldName() throws Exception {
        mockMvc.perform(get("/wrong-password"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("INVALID_REQUEST"))
                .andExpect(jsonPath("$.message").value("Parola hatalı"))
                .andExpect(jsonPath("$.fields.length()").value(1))
                .andExpect(jsonPath("$.fields[0]").value("currentPassword"));
    }

    @Test
    void tooManyRequestsReturns429() throws Exception {
        mockMvc.perform(get("/too-many-requests"))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.error").value("TOO_MANY_REQUESTS"));
    }

    @Test
    void routeNotFoundReturns422() throws Exception {
        mockMvc.perform(get("/route-not-found"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error").value("ROUTE_NOT_FOUND"))
                .andExpect(jsonPath("$.message").isNotEmpty())
                .andExpect(content().string(not(containsString(SECRET_DETAIL))));
    }

    @Test
    void fuelPriceMissingReturns422() throws Exception {
        mockMvc.perform(get("/fuel-price-missing"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.error").value("FUEL_PRICE_MISSING"))
                .andExpect(jsonPath("$.message").isNotEmpty())
                .andExpect(content().string(not(containsString(SECRET_DETAIL))));
    }

    @Test
    void routingUnavailableReturns503() throws Exception {
        mockMvc.perform(get("/routing-unavailable"))
                .andExpect(status().isServiceUnavailable())
                .andExpect(jsonPath("$.error").value("ROUTING_UNAVAILABLE"))
                .andExpect(jsonPath("$.message").isNotEmpty())
                .andExpect(content().string(not(containsString(SECRET_DETAIL))));
    }

    @Test
    void geocodingUnavailableReturns503() throws Exception {
        mockMvc.perform(get("/geocoding-unavailable"))
                .andExpect(status().isServiceUnavailable())
                .andExpect(jsonPath("$.error").value("GEOCODING_UNAVAILABLE"))
                .andExpect(jsonPath("$.message").isNotEmpty())
                .andExpect(content().string(not(containsString(SECRET_DETAIL))));
    }

    @Test
    void fuelSyncUnavailableReturns503() throws Exception {
        mockMvc.perform(get("/fuel-sync-unavailable"))
                .andExpect(status().isServiceUnavailable())
                .andExpect(jsonPath("$.error").value("FUEL_SYNC_UNAVAILABLE"))
                .andExpect(jsonPath("$.message").isNotEmpty())
                .andExpect(content().string(not(containsString(SECRET_DETAIL))));
    }

    @Test
    void missingAuthenticationReturns401() throws Exception {
        mockMvc.perform(get("/authentication-required"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("UNAUTHORIZED"))
                .andExpect(jsonPath("$.message").isNotEmpty())
                .andExpect(content().string(not(containsString(SECRET_DETAIL))));
    }

    @Test
    void accessDeniedReturns401ForGuest() throws Exception {
        authenticate(new AnonymousAuthenticationToken("anahtar", "guest",
                AuthorityUtils.createAuthorityList("CATALOG_READ")));

        mockMvc.perform(get("/access-denied"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.error").value("UNAUTHORIZED"))
                .andExpect(content().string(not(containsString(SECRET_DETAIL))));
    }

    @Test
    void accessDeniedReturns403ForUser() throws Exception {
        authenticate(UsernamePasswordAuthenticationToken.authenticated("kullanici", null,
                AuthorityUtils.createAuthorityList("CATALOG_READ")));

        mockMvc.perform(get("/access-denied"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.error").value("FORBIDDEN"))
                .andExpect(content().string(not(containsString(SECRET_DETAIL))));
    }

    private static void authenticate(Authentication authentication) {
        SecurityContextHolder.getContext().setAuthentication(authentication);
    }

    record SampleRequestDto(@NotBlank(message = "Ad boş olamaz") String name) {
    }

    @RestController
    static class ThrowingController {

        @GetMapping("/not-found")
        void notFound() {
            throw new ResourceNotFoundException("Araç bulunamadı");
        }

        @GetMapping("/illegal-argument")
        void illegalArgument() {
            throw new IllegalArgumentException("Geçersiz değer");
        }

        @PostMapping("/validated")
        void validated(@Valid @RequestBody SampleRequestDto request) {
        }

        @GetMapping("/with-param")
        void withParam(@RequestParam("id") Long id) {
        }

        @GetMapping("/response-status/{code}")
        void responseStatus(@PathVariable("code") int code) {
            throw new ResponseStatusException(HttpStatus.valueOf(code), SECRET_DETAIL);
        }

        @GetMapping("/invalid-credentials")
        void invalidCredentials() {
            throw new InvalidCredentialsException();
        }

        @GetMapping("/refresh-token-invalid")
        void refreshTokenInvalid() {
            throw new RefreshTokenInvalidException();
        }

        @GetMapping("/account-blocked")
        void accountBlocked() {
            throw new AccountBlockedException();
        }

        @GetMapping("/email-already-exists")
        void emailAlreadyExists() {
            throw new EmailAlreadyExistsException();
        }

        @GetMapping("/last-super-admin")
        void lastSuperAdmin() {
            throw new LastSuperAdminException();
        }

        @GetMapping("/suggestion-limit")
        void suggestionLimit() {
            throw new SuggestionLimitExceededException();
        }

        @GetMapping("/suggestion-already-reviewed")
        void suggestionAlreadyReviewed() {
            throw new SuggestionAlreadyReviewedException();
        }

        @GetMapping("/catalog-duplicate")
        void catalogDuplicate() {
            throw new CatalogDuplicateException();
        }

        @GetMapping("/catalog-in-use")
        void catalogInUse() {
            throw new CatalogInUseException();
        }

        @GetMapping("/toll-name-exists")
        void tollNameExists() {
            throw new TollNameExistsException();
        }

        @GetMapping("/route-name-exists")
        void routeNameExists() {
            throw new RouteNameExistsException();
        }

        @GetMapping("/route-limit")
        void routeLimit() {
            throw new RouteLimitExceededException();
        }

        @GetMapping("/route-vehicle-missing")
        void routeVehicleMissing() {
            throw new RouteVehicleMissingException();
        }

        @GetMapping("/real-consumption-unavailable")
        void realConsumptionUnavailable() {
            throw new RealConsumptionUnavailableException();
        }

        @GetMapping("/invalid-field")
        void invalidField() {
            throw new InvalidFieldException("odometerKm", "Kilometre geçersiz");
        }

        @GetMapping("/wrong-password")
        void wrongPassword() {
            throw new WrongPasswordException("currentPassword");
        }

        @GetMapping("/too-many-requests")
        void tooManyRequests() {
            throw new TooManyRequestsException();
        }

        @GetMapping("/route-not-found")
        void routeNotFound() {
            throw new RouteNotFoundException();
        }

        @GetMapping("/fuel-price-missing")
        void fuelPriceMissing() {
            throw new FuelPriceMissingException();
        }

        @GetMapping("/routing-unavailable")
        void routingUnavailable() {
            throw new RoutingUnavailableException();
        }

        @GetMapping("/geocoding-unavailable")
        void geocodingUnavailable() {
            throw new GeocodingUnavailableException();
        }

        @GetMapping("/fuel-sync-unavailable")
        void fuelSyncUnavailable() {
            throw new FuelSyncUnavailableException();
        }

        @GetMapping("/authentication-required")
        void missingAuthentication() {
            throw new AuthenticationCredentialsNotFoundException(SECRET_DETAIL);
        }

        @GetMapping("/access-denied")
        void accessDenied() {
            throw new AccessDeniedException(SECRET_DETAIL);
        }

        @GetMapping("/unexpected")
        void unexpected() {
            throw new RuntimeException(SECRET_DETAIL);
        }
    }
}
