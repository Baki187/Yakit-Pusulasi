package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.FuelPriceResponseDto;
import com.yolhesaplayici.service.FuelPriceService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/fuel")
@RequiredArgsConstructor
public class FuelController {

    private final FuelPriceService fuelPriceService;

    /** GET /api/fuel/prices */
    @PreAuthorize("hasAuthority('CATALOG_READ')")
    @GetMapping("/prices")
    public ResponseEntity<List<FuelPriceResponseDto>> getPrices() {
        return ResponseEntity.ok(fuelPriceService.getPrices());
    }

    /** GET /api/fuel/prices/{type} */
    @PreAuthorize("hasAuthority('CATALOG_READ')")
    @GetMapping("/prices/{type}")
    public ResponseEntity<FuelPriceResponseDto> getPrice(@PathVariable String type) {
        return ResponseEntity.ok(fuelPriceService.getPrice(type));
    }
}
