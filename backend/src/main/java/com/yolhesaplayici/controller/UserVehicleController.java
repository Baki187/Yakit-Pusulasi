package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.UserVehicleRequestDto;
import com.yolhesaplayici.dto.UserVehicleResponseDto;
import com.yolhesaplayici.entity.UserVehicle;
import com.yolhesaplayici.mapper.UserVehicleMapper;
import com.yolhesaplayici.service.UserVehicleService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/users/{userId}/vehicles")
@RequiredArgsConstructor
public class UserVehicleController {

    private final UserVehicleService userVehicleService;
    private final UserVehicleMapper userVehicleMapper;

    /** GET /api/users/{userId}/vehicles */
    @GetMapping
    public ResponseEntity<List<UserVehicleResponseDto>> getVehicles(@PathVariable String userId) {
        List<UserVehicle> vehicles = userVehicleService.getVehicles(userId);
        return ResponseEntity.ok(userVehicleMapper.toResponseDtoList(vehicles));
    }

    /** POST /api/users/{userId}/vehicles */
    @PostMapping
    public ResponseEntity<UserVehicleResponseDto> addVehicle(
            @PathVariable String userId,
            @Valid @RequestBody UserVehicleRequestDto vehicleDto) {
        UserVehicle vehicle = userVehicleMapper.toEntity(vehicleDto);
        UserVehicle saved = userVehicleService.addVehicle(userId, vehicle);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(userVehicleMapper.toResponseDto(saved));
    }

    /** PUT /api/users/{userId}/vehicles/{id} */
    @PutMapping("/{vehicleId}")
    public ResponseEntity<UserVehicleResponseDto> updateVehicle(
            @PathVariable String userId,
            @PathVariable Long vehicleId,
            @Valid @RequestBody UserVehicleRequestDto updatesDto) {
        UserVehicle updates = userVehicleMapper.toEntity(updatesDto);
        UserVehicle updated = userVehicleService.updateVehicle(userId, vehicleId, updates);
        return ResponseEntity.ok(userVehicleMapper.toResponseDto(updated));
    }

    /** PATCH /api/users/{userId}/vehicles/{id}/primary */
    @PatchMapping("/{vehicleId}/primary")
    public ResponseEntity<UserVehicleResponseDto> setPrimary(
            @PathVariable String userId,
            @PathVariable Long vehicleId) {
        UserVehicle updated = userVehicleService.setPrimary(userId, vehicleId);
        return ResponseEntity.ok(userVehicleMapper.toResponseDto(updated));
    }

    /** DELETE /api/users/{userId}/vehicles/{id} */
    @DeleteMapping("/{vehicleId}")
    public ResponseEntity<Void> deleteVehicle(
            @PathVariable String userId,
            @PathVariable Long vehicleId) {
        userVehicleService.deleteVehicle(userId, vehicleId);
        return ResponseEntity.noContent().build();
    }
}
