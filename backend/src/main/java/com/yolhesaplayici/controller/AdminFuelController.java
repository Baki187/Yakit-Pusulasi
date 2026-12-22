package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.AdminFuelPricesResponseDto;
import com.yolhesaplayici.dto.FuelPriceUpdateRequestDto;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.FuelPriceService;
import com.yolhesaplayici.service.FuelPriceSyncService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/fuel")
@RequiredArgsConstructor
public class AdminFuelController {

    private final FuelPriceService fuelPriceService;
    private final FuelPriceSyncService fuelPriceSyncService;

    /** GET /api/admin/fuel/prices */
    @PreAuthorize("hasAuthority('FUEL_PRICE_UPDATE')")
    @GetMapping("/prices")
    public ResponseEntity<AdminFuelPricesResponseDto> getPrices() {
        return ResponseEntity.ok(currentPrices());
    }

    /** PUT /api/admin/fuel/prices */
    @PreAuthorize("hasAuthority('FUEL_PRICE_UPDATE')")
    @PutMapping("/prices")
    public ResponseEntity<AdminFuelPricesResponseDto> updatePrices(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @Valid @RequestBody FuelPriceUpdateRequestDto dto) {
        fuelPriceService.update(actor.id(), dto.items());
        return ResponseEntity.ok(currentPrices());
    }

    /** POST /api/admin/fuel/prices/sync */
    @PreAuthorize("hasAuthority('FUEL_PRICE_UPDATE')")
    @PostMapping("/prices/sync")
    public ResponseEntity<AdminFuelPricesResponseDto> syncPrices(@AuthenticationPrincipal AuthenticatedUser actor) {
        fuelPriceSyncService.sync(actor.id());
        return ResponseEntity.ok(currentPrices());
    }

    private AdminFuelPricesResponseDto currentPrices() {
        return new AdminFuelPricesResponseDto(fuelPriceService.getAdminPrices(),
                fuelPriceSyncService.isEnabled(), fuelPriceService.getMaxAgeDays());
    }
}
