package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.FuelPriceResponseDto;
import com.yolhesaplayici.dto.FuelPriceUpdateRequestDto;
import com.yolhesaplayici.dto.VehicleSuggestionResponseDto;
import com.yolhesaplayici.entity.FuelPrice;
import com.yolhesaplayici.mapper.FuelPriceMapper;
import com.yolhesaplayici.mapper.VehicleMapper;
import com.yolhesaplayici.service.FuelPriceService;
import com.yolhesaplayici.service.VehicleService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/admin")
@RequiredArgsConstructor
public class AdminController {

    private final VehicleService vehicleService;
    private final VehicleMapper vehicleMapper;
    private final FuelPriceService fuelPriceService;
    private final FuelPriceMapper fuelPriceMapper;

    /** GET /api/admin/suggestions */
    @PreAuthorize("hasAuthority('SUGGESTION_REVIEW')")
    @GetMapping("/suggestions")
    public ResponseEntity<List<VehicleSuggestionResponseDto>> getPendingSuggestions() {
        return ResponseEntity.ok(vehicleMapper.toSuggestionDtoList(vehicleService.getPendingSuggestions()));
    }

    /** PUT /api/admin/suggestions/{id}/approve */
    @PreAuthorize("hasAuthority('SUGGESTION_REVIEW')")
    @PutMapping("/suggestions/{id}/approve")
    public ResponseEntity<VehicleSuggestionResponseDto> approve(
            @PathVariable Long id,
            @RequestBody(required = false) Map<String, String> body) {
        String note = body != null ? body.get("adminNote") : null;
        return ResponseEntity.ok(vehicleMapper.toSuggestionDto(vehicleService.approveSuggestion(id, note)));
    }

    /** PUT /api/admin/suggestions/{id}/reject */
    @PreAuthorize("hasAuthority('SUGGESTION_REVIEW')")
    @PutMapping("/suggestions/{id}/reject")
    public ResponseEntity<VehicleSuggestionResponseDto> reject(
            @PathVariable Long id,
            @RequestBody(required = false) Map<String, String> body) {
        String note = body != null ? body.get("adminNote") : null;
        return ResponseEntity.ok(vehicleMapper.toSuggestionDto(vehicleService.rejectSuggestion(id, note)));
    }

    /** PUT /api/admin/fuel/prices */
    @PreAuthorize("hasAuthority('FUEL_PRICE_UPDATE')")
    @PutMapping("/fuel/prices")
    public ResponseEntity<List<FuelPriceResponseDto>> updateFuelPrices(
            @RequestBody List<FuelPriceUpdateRequestDto> dtos) {
        List<FuelPrice> updated = fuelPriceService.updateFuelPrices(dtos);
        return ResponseEntity.ok(fuelPriceMapper.toDtoList(updated));
    }

    /** POST /api/admin/fuel/prices/sync */
    @PreAuthorize("hasAuthority('FUEL_PRICE_UPDATE')")
    @PostMapping("/fuel/prices/sync")
    public ResponseEntity<List<FuelPriceResponseDto>> syncFuelPrices() {
        List<FuelPrice> updated = fuelPriceService.syncFuelPricesManual();
        return ResponseEntity.ok(fuelPriceMapper.toDtoList(updated));
    }
}