package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.RouteRecalculateRequestDto;
import com.yolhesaplayici.dto.RouteRecalculateResponseDto;
import com.yolhesaplayici.dto.SavedRouteRequestDto;
import com.yolhesaplayici.dto.SavedRouteResponseDto;
import com.yolhesaplayici.dto.SavedRouteSummaryDto;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.SavedRouteService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/me/routes")
@RequiredArgsConstructor
public class SavedRouteController {

    private final SavedRouteService savedRouteService;

    /** GET /api/me/routes */
    @PreAuthorize("hasAuthority('ROUTE_OWN_MANAGE')")
    @GetMapping
    public ResponseEntity<List<SavedRouteSummaryDto>> list(
            @AuthenticationPrincipal AuthenticatedUser user,
            @RequestParam(required = false) String q) {
        return ResponseEntity.ok(savedRouteService.list(user.id(), q));
    }

    /** POST /api/me/routes */
    @PreAuthorize("hasAuthority('ROUTE_OWN_MANAGE')")
    @PostMapping
    public ResponseEntity<SavedRouteResponseDto> create(
            @AuthenticationPrincipal AuthenticatedUser user,
            @Valid @RequestBody SavedRouteRequestDto request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(savedRouteService.create(user.id(), request));
    }

    /** GET /api/me/routes/{id} */
    @PreAuthorize("hasAuthority('ROUTE_OWN_MANAGE')")
    @GetMapping("/{id}")
    public ResponseEntity<SavedRouteResponseDto> get(
            @AuthenticationPrincipal AuthenticatedUser user,
            @PathVariable Long id) {
        return ResponseEntity.ok(savedRouteService.get(user.id(), id));
    }

    /** PUT /api/me/routes/{id} */
    @PreAuthorize("hasAuthority('ROUTE_OWN_MANAGE')")
    @PutMapping("/{id}")
    public ResponseEntity<SavedRouteResponseDto> update(
            @AuthenticationPrincipal AuthenticatedUser user,
            @PathVariable Long id,
            @Valid @RequestBody SavedRouteRequestDto request) {
        return ResponseEntity.ok(savedRouteService.update(user.id(), id, request));
    }

    /** DELETE /api/me/routes/{id} */
    @PreAuthorize("hasAuthority('ROUTE_OWN_MANAGE')")
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(
            @AuthenticationPrincipal AuthenticatedUser user,
            @PathVariable Long id) {
        savedRouteService.delete(user.id(), id);
        return ResponseEntity.noContent().build();
    }

    /** POST /api/me/routes/{id}/calculate — gövde isteğe bağlıdır */
    @PreAuthorize("hasAuthority('ROUTE_OWN_MANAGE')")
    @PostMapping("/{id}/calculate")
    public ResponseEntity<RouteRecalculateResponseDto> calculate(
            @AuthenticationPrincipal AuthenticatedUser user,
            @PathVariable Long id,
            @RequestBody(required = false) RouteRecalculateRequestDto request) {
        Long userVehicleId = request == null ? null : request.userVehicleId();
        return ResponseEntity.ok(savedRouteService.recalculate(user, id, userVehicleId));
    }
}
