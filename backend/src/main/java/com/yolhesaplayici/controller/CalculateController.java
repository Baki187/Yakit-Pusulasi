package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.RouteCostRequest;
import com.yolhesaplayici.dto.RouteCostResponse;
import com.yolhesaplayici.service.CalculationEngineService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;
import com.yolhesaplayici.exception.RouteNotFoundException;
import com.yolhesaplayici.exception.OsrmServiceException;
import org.springframework.http.HttpStatus;

@RestController
@RequestMapping("/api/calculate")
@RequiredArgsConstructor
public class CalculateController {

    private final CalculationEngineService calculationEngineService;

    @PreAuthorize("hasAuthority('CALC_RUN')")
    @PostMapping("/route-cost")
    public ResponseEntity<RouteCostResponse> calculateRouteCost(@Valid @RequestBody RouteCostRequest request) {
        RouteCostResponse response = calculationEngineService.calculateRouteCost(request);
        return ResponseEntity.ok(response);
    }

    @ExceptionHandler(RouteNotFoundException.class)
    public ResponseEntity<String> handleRouteNotFound(RouteNotFoundException ex) {
        return ResponseEntity.status(HttpStatus.UNPROCESSABLE_ENTITY).body(ex.getMessage());
    }

    @ExceptionHandler(OsrmServiceException.class)
    public ResponseEntity<String> handleOsrmServiceError(OsrmServiceException ex) {
        return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(ex.getMessage());
    }
}
