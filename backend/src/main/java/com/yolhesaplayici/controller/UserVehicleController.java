package com.yolhesaplayici.controller;

import com.yolhesaplayici.entity.UserVehicle;
import com.yolhesaplayici.service.UserVehicleService;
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

    /** GET /api/users/{userId}/vehicles */
    @GetMapping
    public ResponseEntity<List<UserVehicle>> getVehicles(@PathVariable String userId) {
        return ResponseEntity.ok(userVehicleService.getVehicles(userId));
    }

    /** POST /api/users/{userId}/vehicles */
    @PostMapping
    public ResponseEntity<UserVehicle> addVehicle(
            @PathVariable String userId,
            @RequestBody UserVehicle vehicle) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(userVehicleService.addVehicle(userId, vehicle));
    }

    /** PUT /api/users/{userId}/vehicles/{id} */
    @PutMapping("/{vehicleId}")
    public ResponseEntity<UserVehicle> updateVehicle(
            @PathVariable String userId,
            @PathVariable Long vehicleId,
            @RequestBody UserVehicle updates) {
        return ResponseEntity.ok(userVehicleService.updateVehicle(userId, vehicleId, updates));
    }

    /** PATCH /api/users/{userId}/vehicles/{id}/primary */
    @PatchMapping("/{vehicleId}/primary")
    public ResponseEntity<UserVehicle> setPrimary(
            @PathVariable String userId,
            @PathVariable Long vehicleId) {
        return ResponseEntity.ok(userVehicleService.setPrimary(userId, vehicleId));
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
