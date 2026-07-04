package com.yolhesaplayici.controller;

import com.yolhesaplayici.entity.FuelPrice;
import com.yolhesaplayici.service.FuelPriceService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/fuel")
@RequiredArgsConstructor
public class FuelController {

    private final FuelPriceService fuelPriceService;

    /** GET /api/fuel/prices */
    @GetMapping("/prices")
    public ResponseEntity<List<FuelPrice>> getAllPrices() {
        return ResponseEntity.ok(fuelPriceService.getAllPrices());
    }

    /** GET /api/fuel/prices/{type} */
    @GetMapping("/prices/{type}")
    public ResponseEntity<FuelPrice> getPriceByType(@PathVariable String type) {
        return ResponseEntity.ok(fuelPriceService.getPriceByType(type));
    }
}
