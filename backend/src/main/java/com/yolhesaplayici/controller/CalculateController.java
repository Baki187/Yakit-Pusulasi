package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.RouteCostRequestDto;
import com.yolhesaplayici.dto.RouteCostResponseDto;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.CalculationEngineService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/calculate")
@RequiredArgsConstructor
public class CalculateController {

    private final CalculationEngineService calculationEngineService;

    /** POST /api/calculate/route-cost — misafirde {@code user} null'dır */
    @PreAuthorize("hasAuthority('CALC_RUN')")
    @PostMapping("/route-cost")
    public ResponseEntity<RouteCostResponseDto> calculateRouteCost(
            @AuthenticationPrincipal AuthenticatedUser user,
            @Valid @RequestBody RouteCostRequestDto request) {
        return ResponseEntity.ok(calculationEngineService.calculateRouteCost(request, user));
    }
}
