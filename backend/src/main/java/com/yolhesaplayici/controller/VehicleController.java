package com.yolhesaplayici.controller;

import com.yolhesaplayici.entity.Brand;
import com.yolhesaplayici.entity.CarModel;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.VehicleSuggestion;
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

    /** GET /api/vehicles/brands */
    @GetMapping("/brands")
    public ResponseEntity<List<Brand>> getBrands() {
        return ResponseEntity.ok(vehicleService.getAllBrands());
    }

    /** GET /api/vehicles/brands/{brandId}/models */
    @GetMapping("/brands/{brandId}/models")
    public ResponseEntity<List<CarModel>> getModels(@PathVariable Long brandId) {
        return ResponseEntity.ok(vehicleService.getModelsByBrand(brandId));
    }

    /** GET /api/vehicles/models/{modelId}/trims */
    @GetMapping("/models/{modelId}/trims")
    public ResponseEntity<List<Trim>> getTrims(@PathVariable Long modelId) {
        return ResponseEntity.ok(vehicleService.getTrimsByModel(modelId));
    }

    /** GET /api/vehicles/trims/{trimId} */
    @GetMapping("/trims/{trimId}")
    public ResponseEntity<Trim> getTrim(@PathVariable Long trimId) {
        return ResponseEntity.ok(vehicleService.getTrimById(trimId));
    }

    /** POST /api/vehicles/suggestions */
    @PostMapping("/suggestions")
    public ResponseEntity<VehicleSuggestion> submitSuggestion(
            @RequestBody VehicleSuggestion suggestion) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(vehicleService.submitSuggestion(suggestion));
    }
}
