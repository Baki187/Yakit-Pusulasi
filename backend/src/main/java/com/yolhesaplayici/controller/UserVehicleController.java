package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.UserVehicleRequestDto;
import com.yolhesaplayici.dto.UserVehicleResponseDto;
import com.yolhesaplayici.dto.UserVehicleUpdateRequestDto;
import com.yolhesaplayici.entity.UserVehicle;
import com.yolhesaplayici.mapper.UserVehicleMapper;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.ConsumptionResolver;
import com.yolhesaplayici.service.UserVehicleService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/me/vehicles")
@RequiredArgsConstructor
public class UserVehicleController {

    private final UserVehicleService userVehicleService;
    private final UserVehicleMapper userVehicleMapper;
    private final ConsumptionResolver consumptionResolver;

    /** GET /api/me/vehicles */
    @PreAuthorize("hasAuthority('VEHICLE_OWN_MANAGE')")
    @GetMapping
    public ResponseEntity<List<UserVehicleResponseDto>> getVehicles(@AuthenticationPrincipal AuthenticatedUser user) {
        List<UserVehicle> vehicles = userVehicleService.getVehicles(user.id());
        return ResponseEntity.ok(vehicles.stream().map(this::toResponseDto).toList());
    }

    /** POST /api/me/vehicles */
    @PreAuthorize("hasAuthority('VEHICLE_OWN_MANAGE')")
    @PostMapping
    public ResponseEntity<UserVehicleResponseDto> addVehicle(
            @AuthenticationPrincipal AuthenticatedUser user,
            @Valid @RequestBody UserVehicleRequestDto vehicleDto) {
        UserVehicle vehicle = userVehicleMapper.toEntity(vehicleDto);
        UserVehicle saved = userVehicleService.addVehicle(user.id(), vehicle);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(toResponseDto(saved));
    }

    /** PUT /api/me/vehicles/{vehicleId} */
    @PreAuthorize("hasAuthority('VEHICLE_OWN_MANAGE')")
    @PutMapping("/{vehicleId}")
    public ResponseEntity<UserVehicleResponseDto> updateVehicle(
            @AuthenticationPrincipal AuthenticatedUser user,
            @PathVariable Long vehicleId,
            @Valid @RequestBody UserVehicleUpdateRequestDto updatesDto) {
        UserVehicle updates = userVehicleMapper.toEntity(updatesDto);
        UserVehicle updated = userVehicleService.updateVehicle(user.id(), vehicleId, updates);
        return ResponseEntity.ok(toResponseDto(updated));
    }

    /** PATCH /api/me/vehicles/{vehicleId}/primary */
    @PreAuthorize("hasAuthority('VEHICLE_OWN_MANAGE')")
    @PatchMapping("/{vehicleId}/primary")
    public ResponseEntity<UserVehicleResponseDto> setPrimary(
            @AuthenticationPrincipal AuthenticatedUser user,
            @PathVariable Long vehicleId) {
        UserVehicle updated = userVehicleService.setPrimary(user.id(), vehicleId);
        return ResponseEntity.ok(toResponseDto(updated));
    }

    /** DELETE /api/me/vehicles/{vehicleId} */
    @PreAuthorize("hasAuthority('VEHICLE_OWN_MANAGE')")
    @DeleteMapping("/{vehicleId}")
    public ResponseEntity<Void> deleteVehicle(
            @AuthenticationPrincipal AuthenticatedUser user,
            @PathVariable Long vehicleId) {
        userVehicleService.deleteVehicle(user.id(), vehicleId);
        return ResponseEntity.noContent().build();
    }

    private UserVehicleResponseDto toResponseDto(UserVehicle vehicle) {
        return userVehicleMapper.toResponseDto(vehicle, consumptionResolver.resolve(vehicle.getTrim(), vehicle));
    }
}
