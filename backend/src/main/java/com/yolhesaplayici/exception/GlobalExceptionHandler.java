package com.yolhesaplayici.exception;

import com.yolhesaplayici.dto.ApiErrorDto;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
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

    @ExceptionHandler(VehicleLimitExceededException.class)
    public ResponseEntity<ApiErrorDto> handleVehicleLimit(VehicleLimitExceededException ex) {
        return error(HttpStatus.CONFLICT, "MAX_VEHICLE_LIMIT_REACHED", ex.getMessage());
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

    /** Servislerin durum koduyla fırlattığı hatalar (ör. CalculationEngineService); durum kodu korunur. */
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
