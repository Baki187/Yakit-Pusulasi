package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.BrandResponseDto;
import com.yolhesaplayici.dto.CarModelResponseDto;
import com.yolhesaplayici.dto.TrimDetailResponseDto;
import com.yolhesaplayici.dto.VehicleSuggestionRequestDto;
import com.yolhesaplayici.dto.VehicleSuggestionResponseDto;
import com.yolhesaplayici.entity.VehicleSuggestion;
import com.yolhesaplayici.mapper.VehicleMapper;
import com.yolhesaplayici.service.VehicleService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/vehicles")
@RequiredArgsConstructor
public class VehicleController {

    private final VehicleService vehicleService;
    private final VehicleMapper vehicleMapper;

    /** GET /api/vehicles/brands */
    @GetMapping("/brands")
    public ResponseEntity<List<BrandResponseDto>> getBrands() {
        return ResponseEntity.ok(vehicleMapper.toBrandDtoList(vehicleService.getAllBrands()));
    }

    /** GET /api/vehicles/brands/{brandId}/models */
    @GetMapping("/brands/{brandId}/models")
    public ResponseEntity<List<CarModelResponseDto>> getModels(@PathVariable Long brandId) {
        return ResponseEntity.ok(vehicleMapper.toModelDtoList(vehicleService.getModelsByBrand(brandId)));
    }

    /** GET /api/vehicles/models/{modelId}/trims */
    @GetMapping("/models/{modelId}/trims")
    public ResponseEntity<List<TrimDetailResponseDto>> getTrims(@PathVariable Long modelId) {
        return ResponseEntity.ok(vehicleMapper.toTrimDetailDtoList(vehicleService.getTrimsByModel(modelId)));
    }

    /** GET /api/vehicles/trims/{trimId} */
    @GetMapping("/trims/{trimId}")
    public ResponseEntity<TrimDetailResponseDto> getTrim(@PathVariable Long trimId) {
        return ResponseEntity.ok(vehicleMapper.toTrimDetailDto(vehicleService.getTrimById(trimId)));
    }

    /** POST /api/vehicles/suggestions */
    @PostMapping("/suggestions")
    public ResponseEntity<VehicleSuggestionResponseDto> submitSuggestion(
            @RequestBody VehicleSuggestionRequestDto dto,
            @RequestAttribute(value = "userId", required = false) String userId) {
        VehicleSuggestion suggestion = vehicleMapper.toEntity(dto);
        suggestion.setUserId(userId);
        VehicleSuggestion saved = vehicleService.submitSuggestion(suggestion);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(vehicleMapper.toSuggestionDto(saved));
    }
}

