package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.FuelPriceResponseDto;
import com.yolhesaplayici.mapper.FuelPriceMapper;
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
    private final FuelPriceMapper fuelPriceMapper;

    /** GET /api/fuel/prices */
    @GetMapping("/prices")
    public ResponseEntity<List<FuelPriceResponseDto>> getAllPrices() {
        return ResponseEntity.ok(fuelPriceMapper.toDtoList(fuelPriceService.getAllPrices()));
    }

    /** GET /api/fuel/prices/{type} */
    @GetMapping("/prices/{type}")
    public ResponseEntity<FuelPriceResponseDto> getPriceByType(@PathVariable String type) {
        return ResponseEntity.ok(fuelPriceMapper.toDto(fuelPriceService.getPriceByType(type)));
    }
}

