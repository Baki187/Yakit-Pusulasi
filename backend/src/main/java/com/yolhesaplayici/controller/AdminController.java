package com.yolhesaplayici.controller;

import com.yolhesaplayici.entity.VehicleSuggestion;
import com.yolhesaplayici.service.VehicleService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/admin")
@RequiredArgsConstructor
public class AdminController {

    private final VehicleService vehicleService;

    /** GET /api/admin/suggestions */
    @GetMapping("/suggestions")
    public ResponseEntity<List<VehicleSuggestion>> getPendingSuggestions() {
        return ResponseEntity.ok(vehicleService.getPendingSuggestions());
    }

    /** PUT /api/admin/suggestions/{id}/approve */
    @PutMapping("/suggestions/{id}/approve")
    public ResponseEntity<VehicleSuggestion> approve(
            @PathVariable Long id,
            @RequestBody(required = false) Map<String, String> body) {
        String note = body != null ? body.get("adminNote") : null;
        return ResponseEntity.ok(vehicleService.approveSuggestion(id, note));
    }

    /** PUT /api/admin/suggestions/{id}/reject */
    @PutMapping("/suggestions/{id}/reject")
    public ResponseEntity<VehicleSuggestion> reject(
            @PathVariable Long id,
            @RequestBody(required = false) Map<String, String> body) {
        String note = body != null ? body.get("adminNote") : null;
        return ResponseEntity.ok(vehicleService.rejectSuggestion(id, note));
    }
}
