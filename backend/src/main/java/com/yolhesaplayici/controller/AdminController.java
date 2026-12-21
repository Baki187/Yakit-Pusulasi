package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.FuelPriceResponseDto;
import com.yolhesaplayici.dto.FuelPriceUpdateRequestDto;
import com.yolhesaplayici.entity.FuelPrice;
import com.yolhesaplayici.mapper.FuelPriceMapper;
import com.yolhesaplayici.service.FuelPriceService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/admin")
@RequiredArgsConstructor
public class AdminController {

    private final FuelPriceService fuelPriceService;
    private final FuelPriceMapper fuelPriceMapper;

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