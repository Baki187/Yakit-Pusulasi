package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.BrandResponseDto;
import com.yolhesaplayici.dto.CarModelResponseDto;
import com.yolhesaplayici.dto.TrimDetailResponseDto;
import com.yolhesaplayici.dto.TrimSearchResultDto;
import com.yolhesaplayici.dto.VehicleSuggestionRequestDto;
import com.yolhesaplayici.dto.VehicleSuggestionResponseDto;
import com.yolhesaplayici.mapper.VehicleMapper;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.VehicleService;
import com.yolhesaplayici.service.VehicleSuggestionService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/vehicles")
@RequiredArgsConstructor
public class VehicleController {

    private final VehicleService vehicleService;
    private final VehicleSuggestionService suggestionService;
    private final VehicleMapper vehicleMapper;

    /** GET /api/vehicles/brands */
    @PreAuthorize("hasAuthority('CATALOG_READ')")
    @GetMapping("/brands")
    public ResponseEntity<List<BrandResponseDto>> getBrands() {
        return ResponseEntity.ok(vehicleMapper.toBrandDtoList(vehicleService.getAllBrands()));
    }

    /** GET /api/vehicles/brands/{brandId}/models */
    @PreAuthorize("hasAuthority('CATALOG_READ')")
    @GetMapping("/brands/{brandId}/models")
    public ResponseEntity<List<CarModelResponseDto>> getModels(@PathVariable Long brandId) {
        return ResponseEntity.ok(vehicleMapper.toModelDtoList(vehicleService.getModelsByBrand(brandId)));
    }

    /** GET /api/vehicles/models/{modelId}/trims */
    @PreAuthorize("hasAuthority('CATALOG_READ')")
    @GetMapping("/models/{modelId}/trims")
    public ResponseEntity<List<TrimDetailResponseDto>> getTrims(@PathVariable Long modelId) {
        return ResponseEntity.ok(vehicleMapper.toTrimDetailDtoList(vehicleService.getTrimsByModel(modelId)));
    }

    /** GET /api/vehicles/trims/{trimId} */
    @PreAuthorize("hasAuthority('CATALOG_READ')")
    @GetMapping("/trims/{trimId}")
    public ResponseEntity<TrimDetailResponseDto> getTrim(@PathVariable Long trimId) {
        return ResponseEntity.ok(vehicleMapper.toTrimDetailDto(vehicleService.getTrimById(trimId)));
    }

    /** GET /api/vehicles/search */
    @PreAuthorize("hasAuthority('CATALOG_READ')")
    @GetMapping("/search")
    public ResponseEntity<List<TrimSearchResultDto>> search(@RequestParam String q) {
        return ResponseEntity.ok(vehicleService.search(q));
    }

    /** POST /api/vehicles/suggestions */
    @PreAuthorize("hasAuthority('SUGGESTION_CREATE')")
    @PostMapping("/suggestions")
    public ResponseEntity<VehicleSuggestionResponseDto> submitSuggestion(
            @Valid @RequestBody VehicleSuggestionRequestDto dto,
            @AuthenticationPrincipal AuthenticatedUser user) {
        return ResponseEntity.status(HttpStatus.CREATED).body(suggestionService.submit(user.id(), dto));
    }
}
