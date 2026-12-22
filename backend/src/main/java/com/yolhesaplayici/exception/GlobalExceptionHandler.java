package com.yolhesaplayici.exception;

import com.yolhesaplayici.dto.ApiErrorDto;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.authentication.AuthenticationCredentialsNotFoundException;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.validation.FieldError;
import org.springframework.web.HttpMediaTypeNotSupportedException;
import org.springframework.web.HttpRequestMethodNotSupportedException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.servlet.resource.NoResourceFoundException;

import java.util.List;

/** Tüm istisnaları standart hata JSON'una ({@link ApiErrorDto}) çevirir. */
@Slf4j
@RestControllerAdvice
public class GlobalExceptionHandler {

    private static final String RESOURCE_NOT_FOUND = "RESOURCE_NOT_FOUND";
    private static final String INVALID_REQUEST = "INVALID_REQUEST";
    private static final String INTERNAL_ERROR = "INTERNAL_ERROR";
    private static final String UNEXPECTED_MESSAGE = "Beklenmeyen bir hata oluştu";
    private static final String LOGIN_REQUIRED_MESSAGE = "Bu işlem için giriş yapmanız gerekiyor";

    @ExceptionHandler(VehicleLimitExceededException.class)
    public ResponseEntity<ApiErrorDto> handleVehicleLimit(VehicleLimitExceededException ex) {
        return error(HttpStatus.CONFLICT, "MAX_VEHICLE_LIMIT_REACHED", ex.getMessage());
    }

    @ExceptionHandler(SuggestionLimitExceededException.class)
    public ResponseEntity<ApiErrorDto> handleSuggestionLimit(SuggestionLimitExceededException ex) {
        return error(HttpStatus.CONFLICT, "SUGGESTION_LIMIT_REACHED", ex.getMessage());
    }

    @ExceptionHandler(SuggestionAlreadyReviewedException.class)
    public ResponseEntity<ApiErrorDto> handleSuggestionAlreadyReviewed(SuggestionAlreadyReviewedException ex) {
        return error(HttpStatus.CONFLICT, "SUGGESTION_ALREADY_REVIEWED", ex.getMessage());
    }

    @ExceptionHandler(CatalogDuplicateException.class)
    public ResponseEntity<ApiErrorDto> handleCatalogDuplicate(CatalogDuplicateException ex) {
        return error(HttpStatus.CONFLICT, "CATALOG_DUPLICATE", ex.getMessage());
    }

    @ExceptionHandler(CatalogInUseException.class)
    public ResponseEntity<ApiErrorDto> handleCatalogInUse(CatalogInUseException ex) {
        return error(HttpStatus.CONFLICT, "CATALOG_IN_USE", ex.getMessage());
    }

    @ExceptionHandler(TollNameExistsException.class)
    public ResponseEntity<ApiErrorDto> handleTollNameExists(TollNameExistsException ex) {
        return error(HttpStatus.CONFLICT, "TOLL_NAME_EXISTS", ex.getMessage());
    }

    @ExceptionHandler(RouteNameExistsException.class)
    public ResponseEntity<ApiErrorDto> handleRouteNameExists(RouteNameExistsException ex) {
        return error(HttpStatus.CONFLICT, "ROUTE_NAME_EXISTS", ex.getMessage());
    }

    @ExceptionHandler(RouteLimitExceededException.class)
    public ResponseEntity<ApiErrorDto> handleRouteLimit(RouteLimitExceededException ex) {
        return error(HttpStatus.CONFLICT, "ROUTE_LIMIT_REACHED", ex.getMessage());
    }

    @ExceptionHandler(RouteVehicleMissingException.class)
    public ResponseEntity<ApiErrorDto> handleRouteVehicleMissing(RouteVehicleMissingException ex) {
        return error(HttpStatus.CONFLICT, "ROUTE_VEHICLE_MISSING", ex.getMessage());
    }

    @ExceptionHandler(RealConsumptionUnavailableException.class)
    public ResponseEntity<ApiErrorDto> handleRealConsumptionUnavailable(RealConsumptionUnavailableException ex) {
        return error(HttpStatus.CONFLICT, "REAL_CONSUMPTION_UNAVAILABLE", ex.getMessage());
    }

    @ExceptionHandler(ResourceNotFoundException.class)
    public ResponseEntity<ApiErrorDto> handleNotFound(ResourceNotFoundException ex) {
        return error(HttpStatus.NOT_FOUND, RESOURCE_NOT_FOUND, ex.getMessage());
    }

    /** Bilinmeyen yol */
    @ExceptionHandler(NoResourceFoundException.class)
    public ResponseEntity<ApiErrorDto> handleUnknownPath(NoResourceFoundException ex) {
        return error(HttpStatus.NOT_FOUND, RESOURCE_NOT_FOUND, "Kaynak bulunamadı");
    }

    @ExceptionHandler(IllegalArgumentException.class)
    public ResponseEntity<ApiErrorDto> handleBadRequest(IllegalArgumentException ex) {
        return error(HttpStatus.BAD_REQUEST, INVALID_REQUEST, ex.getMessage());
    }

    @ExceptionHandler(InvalidFieldException.class)
    public ResponseEntity<ApiErrorDto> handleInvalidField(InvalidFieldException ex) {
        return ResponseEntity.badRequest()
                .body(ApiErrorDto.of(INVALID_REQUEST, ex.getMessage(), List.of(ex.getField())));
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ApiErrorDto> handleValidation(MethodArgumentNotValidException ex) {
        FieldError fieldError = ex.getBindingResult().getFieldError();
        String message = fieldError != null
                ? fieldError.getField() + ": " + fieldError.getDefaultMessage()
                : "Geçersiz istek"; // yalnızca sınıf düzeyinde kısıt ihlali varsa
        List<String> fields = ex.getBindingResult().getFieldErrors().stream()
                .map(FieldError::getField)
                .distinct()
                .toList();
        return ResponseEntity.badRequest().body(ApiErrorDto.of(INVALID_REQUEST, message, fields));
    }

    @ExceptionHandler(HttpMessageNotReadableException.class)
    public ResponseEntity<ApiErrorDto> handleUnreadableBody(HttpMessageNotReadableException ex) {
        return error(HttpStatus.BAD_REQUEST, INVALID_REQUEST, "İstek gövdesi okunamadı");
    }

    @ExceptionHandler({MissingServletRequestParameterException.class, MethodArgumentTypeMismatchException.class})
    public ResponseEntity<ApiErrorDto> handleBadParameter(Exception ex) {
        return error(HttpStatus.BAD_REQUEST, INVALID_REQUEST, "Geçersiz veya eksik istek parametresi");
    }

    @ExceptionHandler(HttpRequestMethodNotSupportedException.class)
    public ResponseEntity<ApiErrorDto> handleMethodNotSupported(HttpRequestMethodNotSupportedException ex) {
        return error(HttpStatus.METHOD_NOT_ALLOWED, "METHOD_NOT_ALLOWED", "Bu yol için yöntem desteklenmiyor");
    }

    @ExceptionHandler(HttpMediaTypeNotSupportedException.class)
    public ResponseEntity<ApiErrorDto> handleMediaTypeNotSupported(HttpMediaTypeNotSupportedException ex) {
        return error(HttpStatus.UNSUPPORTED_MEDIA_TYPE, INVALID_REQUEST, "Desteklenmeyen içerik türü");
    }

    @ExceptionHandler(InvalidCredentialsException.class)
    public ResponseEntity<ApiErrorDto> handleInvalidCredentials(InvalidCredentialsException ex) {
        return error(HttpStatus.UNAUTHORIZED, "INVALID_CREDENTIALS", ex.getMessage());
    }

    @ExceptionHandler(RefreshTokenInvalidException.class)
    public ResponseEntity<ApiErrorDto> handleRefreshTokenInvalid(RefreshTokenInvalidException ex) {
        return error(HttpStatus.UNAUTHORIZED, "REFRESH_TOKEN_INVALID", ex.getMessage());
    }

    @ExceptionHandler(AccountBlockedException.class)
    public ResponseEntity<ApiErrorDto> handleAccountBlocked(AccountBlockedException ex) {
        return error(HttpStatus.FORBIDDEN, "ACCOUNT_BLOCKED", ex.getMessage());
    }

    @ExceptionHandler(EmailAlreadyExistsException.class)
    public ResponseEntity<ApiErrorDto> handleEmailAlreadyExists(EmailAlreadyExistsException ex) {
        return error(HttpStatus.CONFLICT, "EMAIL_ALREADY_EXISTS", ex.getMessage());
    }

    @ExceptionHandler(LastSuperAdminException.class)
    public ResponseEntity<ApiErrorDto> handleLastSuperAdmin(LastSuperAdminException ex) {
        return error(HttpStatus.CONFLICT, "LAST_SUPER_ADMIN", ex.getMessage());
    }

    @ExceptionHandler(WrongPasswordException.class)
    public ResponseEntity<ApiErrorDto> handleWrongPassword(WrongPasswordException ex) {
        return ResponseEntity.badRequest()
                .body(ApiErrorDto.of(INVALID_REQUEST, ex.getMessage(), List.of(ex.getField())));
    }

    @ExceptionHandler(TooManyRequestsException.class)
    public ResponseEntity<ApiErrorDto> handleTooManyRequests(TooManyRequestsException ex) {
        return error(HttpStatus.TOO_MANY_REQUESTS, "TOO_MANY_REQUESTS", ex.getMessage());
    }

    @ExceptionHandler(RouteNotFoundException.class)
    public ResponseEntity<ApiErrorDto> handleRouteNotFound(RouteNotFoundException ex) {
        return error(HttpStatus.UNPROCESSABLE_ENTITY, "ROUTE_NOT_FOUND", ex.getMessage());
    }

    @ExceptionHandler(FuelPriceMissingException.class)
    public ResponseEntity<ApiErrorDto> handleFuelPriceMissing(FuelPriceMissingException ex) {
        return error(HttpStatus.UNPROCESSABLE_ENTITY, "FUEL_PRICE_MISSING", ex.getMessage());
    }

    @ExceptionHandler(RoutingUnavailableException.class)
    public ResponseEntity<ApiErrorDto> handleRoutingUnavailable(RoutingUnavailableException ex) {
        return error(HttpStatus.SERVICE_UNAVAILABLE, "ROUTING_UNAVAILABLE", ex.getMessage());
    }

    @ExceptionHandler(GeocodingUnavailableException.class)
    public ResponseEntity<ApiErrorDto> handleGeocodingUnavailable(GeocodingUnavailableException ex) {
        return error(HttpStatus.SERVICE_UNAVAILABLE, "GEOCODING_UNAVAILABLE", ex.getMessage());
    }

    @ExceptionHandler(FuelSyncUnavailableException.class)
    public ResponseEntity<ApiErrorDto> handleFuelSyncUnavailable(FuelSyncUnavailableException ex) {
        return error(HttpStatus.SERVICE_UNAVAILABLE, "FUEL_SYNC_UNAVAILABLE", ex.getMessage());
    }

    /** Misafire açık bir uçta giriş gerektiren istek (ör. kayıtlı araçla hesaplama) */
    @ExceptionHandler(AuthenticationCredentialsNotFoundException.class)
    public ResponseEntity<ApiErrorDto> handleAuthenticationRequired(AuthenticationCredentialsNotFoundException ex) {
        return error(HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", LOGIN_REQUIRED_MESSAGE);
    }

    /** {@code @PreAuthorize} reddi: misafire 401 (giriş yapmalı), kullanıcıya 403 (yetkisi yok) */
    @ExceptionHandler(AccessDeniedException.class)
    public ResponseEntity<ApiErrorDto> handleAccessDenied(AccessDeniedException ex) {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || authentication instanceof AnonymousAuthenticationToken) {
            return error(HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", LOGIN_REQUIRED_MESSAGE);
        }
        return error(HttpStatus.FORBIDDEN, "FORBIDDEN", "Bu işlem için yetkiniz yok");
    }

    /** Durum koduyla fırlatılan hatalar; durum kodu korunur. */
    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<ApiErrorDto> handleResponseStatus(ResponseStatusException ex) {
        HttpStatusCode status = ex.getStatusCode();
        if (status.is5xxServerError()) {
            log.error("Sunucu hatası", ex);
            return error(status, INTERNAL_ERROR, UNEXPECTED_MESSAGE);
        }
        String code = status.value() == HttpStatus.NOT_FOUND.value() ? RESOURCE_NOT_FOUND : INVALID_REQUEST;
        return error(status, code, reasonOf(ex));
    }

    /** Diğer hepsi: ayrıntı yalnızca log'a yazılır, yanıta konmaz. */
    @ExceptionHandler(Exception.class)
    public ResponseEntity<ApiErrorDto> handleUnexpected(Exception ex) {
        log.error("Beklenmeyen hata", ex);
        return error(HttpStatus.INTERNAL_SERVER_ERROR, INTERNAL_ERROR, UNEXPECTED_MESSAGE);
    }

    private static String reasonOf(ResponseStatusException ex) {
        if (ex.getReason() != null && !ex.getReason().isBlank()) {
            return ex.getReason();
        }
        HttpStatus standard = HttpStatus.resolve(ex.getStatusCode().value());
        return standard != null ? standard.getReasonPhrase() : ex.getStatusCode().toString();
    }

    private static ResponseEntity<ApiErrorDto> error(HttpStatusCode status, String code, String message) {
        return ResponseEntity.status(status).body(ApiErrorDto.of(code, message));
    }
}
