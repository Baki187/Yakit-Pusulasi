package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.ApplyRealConsumptionResponseDto;
import com.yolhesaplayici.dto.FuelLogRequestDto;
import com.yolhesaplayici.dto.FuelLogResponseDto;
import com.yolhesaplayici.dto.FuelStatsResponseDto;
import com.yolhesaplayici.dto.PageResponseDto;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.FuelLogService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.format.annotation.DateTimeFormat;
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

import java.time.LocalDate;

@RestController
@RequestMapping("/api/me")
@RequiredArgsConstructor
public class FuelLogController {

    private final FuelLogService fuelLogService;

    /** GET /api/me/fuel-logs */
    @PreAuthorize("hasAuthority('FUEL_LOG_OWN_MANAGE')")
    @GetMapping("/fuel-logs")
    public ResponseEntity<PageResponseDto<FuelLogResponseDto>> list(
            @AuthenticationPrincipal AuthenticatedUser user,
            @RequestParam(required = false) Long vehicleId,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
        return ResponseEntity.ok(fuelLogService.list(user.id(), vehicleId, from, to, page, size));
    }

    /** POST /api/me/fuel-logs */
    @PreAuthorize("hasAuthority('FUEL_LOG_OWN_MANAGE')")
    @PostMapping("/fuel-logs")
    public ResponseEntity<FuelLogResponseDto> create(
            @AuthenticationPrincipal AuthenticatedUser user,
            @Valid @RequestBody FuelLogRequestDto request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(fuelLogService.create(user.id(), request));
    }

    /** PUT /api/me/fuel-logs/{id} */
    @PreAuthorize("hasAuthority('FUEL_LOG_OWN_MANAGE')")
    @PutMapping("/fuel-logs/{id}")
    public ResponseEntity<FuelLogResponseDto> update(
            @AuthenticationPrincipal AuthenticatedUser user,
            @PathVariable Long id,
            @Valid @RequestBody FuelLogRequestDto request) {
        return ResponseEntity.ok(fuelLogService.update(user.id(), id, request));
    }

    /** DELETE /api/me/fuel-logs/{id} */
    @PreAuthorize("hasAuthority('FUEL_LOG_OWN_MANAGE')")
    @DeleteMapping("/fuel-logs/{id}")
    public ResponseEntity<Void> delete(
            @AuthenticationPrincipal AuthenticatedUser user,
            @PathVariable Long id) {
        fuelLogService.delete(user.id(), id);
        return ResponseEntity.noContent().build();
    }

    /** GET /api/me/vehicles/{vehicleId}/fuel-stats */
    @PreAuthorize("hasAuthority('FUEL_LOG_OWN_MANAGE')")
    @GetMapping("/vehicles/{vehicleId}/fuel-stats")
    public ResponseEntity<FuelStatsResponseDto> stats(
            @AuthenticationPrincipal AuthenticatedUser user,
            @PathVariable Long vehicleId,
            @RequestParam(defaultValue = "6") int months) {
        return ResponseEntity.ok(fuelLogService.stats(user.id(), vehicleId, months));
    }

    /** POST /api/me/vehicles/{vehicleId}/apply-real-consumption — araç da değiştiği için iki yetki ister */
    @PreAuthorize("hasAuthority('FUEL_LOG_OWN_MANAGE') and hasAuthority('VEHICLE_OWN_MANAGE')")
    @PostMapping("/vehicles/{vehicleId}/apply-real-consumption")
    public ResponseEntity<ApplyRealConsumptionResponseDto> applyRealConsumption(
            @AuthenticationPrincipal AuthenticatedUser user,
            @PathVariable Long vehicleId) {
        return ResponseEntity.ok(fuelLogService.applyRealConsumption(user.id(), vehicleId));
    }
}
