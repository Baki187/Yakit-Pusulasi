package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.VehicleSuggestionResponseDto;
import com.yolhesaplayici.entity.VehicleSuggestion;
import com.yolhesaplayici.mapper.VehicleMapper;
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
    private final VehicleMapper vehicleMapper;

    /** GET /api/admin/suggestions */
    @GetMapping("/suggestions")
    public ResponseEntity<List<VehicleSuggestionResponseDto>> getPendingSuggestions() {
        return ResponseEntity.ok(vehicleMapper.toSuggestionDtoList(vehicleService.getPendingSuggestions()));
    }

    /** PUT /api/admin/suggestions/{id}/approve */
    @PutMapping("/suggestions/{id}/approve")
    public ResponseEntity<VehicleSuggestionResponseDto> approve(
            @PathVariable Long id,
            @RequestBody(required = false) Map<String, String> body) {
        String note = body != null ? body.get("adminNote") : null;
        return ResponseEntity.ok(vehicleMapper.toSuggestionDto(vehicleService.approveSuggestion(id, note)));
    }

    /** PUT /api/admin/suggestions/{id}/reject */
    @PutMapping("/suggestions/{id}/reject")
    public ResponseEntity<VehicleSuggestionResponseDto> reject(
            @PathVariable Long id,
            @RequestBody(required = false) Map<String, String> body) {
        String note = body != null ? body.get("adminNote") : null;
        return ResponseEntity.ok(vehicleMapper.toSuggestionDto(vehicleService.rejectSuggestion(id, note)));
    }
}

