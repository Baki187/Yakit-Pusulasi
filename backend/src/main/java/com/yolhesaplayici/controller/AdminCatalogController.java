package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.BrandRequestDto;
import com.yolhesaplayici.dto.BrandResponseDto;
import com.yolhesaplayici.dto.CarModelRequestDto;
import com.yolhesaplayici.dto.CarModelResponseDto;
import com.yolhesaplayici.dto.TrimDetailResponseDto;
import com.yolhesaplayici.dto.TrimRequestDto;
import com.yolhesaplayici.mapper.VehicleMapper;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.CatalogAdminService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/catalog")
@RequiredArgsConstructor
public class AdminCatalogController {

    private final CatalogAdminService catalogAdminService;
    private final VehicleMapper vehicleMapper;

    /** POST /api/admin/catalog/brands */
    @PreAuthorize("hasAuthority('CATALOG_MANAGE')")
    @PostMapping("/brands")
    public ResponseEntity<BrandResponseDto> createBrand(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @Valid @RequestBody BrandRequestDto dto) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(vehicleMapper.toBrandDto(catalogAdminService.createBrand(actor.id(), dto)));
    }

    /** PUT /api/admin/catalog/brands/{id} */
    @PreAuthorize("hasAuthority('CATALOG_MANAGE')")
    @PutMapping("/brands/{id}")
    public ResponseEntity<BrandResponseDto> updateBrand(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @PathVariable Long id,
            @Valid @RequestBody BrandRequestDto dto) {
        return ResponseEntity.ok(vehicleMapper.toBrandDto(catalogAdminService.updateBrand(actor.id(), id, dto)));
    }

    /** DELETE /api/admin/catalog/brands/{id} */
    @PreAuthorize("hasAuthority('CATALOG_MANAGE')")
    @DeleteMapping("/brands/{id}")
    public ResponseEntity<Void> deleteBrand(@AuthenticationPrincipal AuthenticatedUser actor, @PathVariable Long id) {
        catalogAdminService.deleteBrand(actor.id(), id);
        return ResponseEntity.noContent().build();
    }

    /** POST /api/admin/catalog/brands/{brandId}/models */
    @PreAuthorize("hasAuthority('CATALOG_MANAGE')")
    @PostMapping("/brands/{brandId}/models")
    public ResponseEntity<CarModelResponseDto> createModel(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @PathVariable Long brandId,
            @Valid @RequestBody CarModelRequestDto dto) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(vehicleMapper.toModelDto(catalogAdminService.createModel(actor.id(), brandId, dto)));
    }

    /** PUT /api/admin/catalog/models/{id} */
    @PreAuthorize("hasAuthority('CATALOG_MANAGE')")
    @PutMapping("/models/{id}")
    public ResponseEntity<CarModelResponseDto> updateModel(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @PathVariable Long id,
            @Valid @RequestBody CarModelRequestDto dto) {
        return ResponseEntity.ok(vehicleMapper.toModelDto(catalogAdminService.updateModel(actor.id(), id, dto)));
    }

    /** DELETE /api/admin/catalog/models/{id} */
    @PreAuthorize("hasAuthority('CATALOG_MANAGE')")
    @DeleteMapping("/models/{id}")
    public ResponseEntity<Void> deleteModel(@AuthenticationPrincipal AuthenticatedUser actor, @PathVariable Long id) {
        catalogAdminService.deleteModel(actor.id(), id);
        return ResponseEntity.noContent().build();
    }

    /** POST /api/admin/catalog/models/{modelId}/trims */
    @PreAuthorize("hasAuthority('CATALOG_MANAGE')")
    @PostMapping("/models/{modelId}/trims")
    public ResponseEntity<TrimDetailResponseDto> createTrim(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @PathVariable Long modelId,
            @Valid @RequestBody TrimRequestDto dto) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(vehicleMapper.toTrimDetailDto(catalogAdminService.createTrim(actor.id(), modelId, dto)));
    }

    /** PUT /api/admin/catalog/trims/{id} */
    @PreAuthorize("hasAuthority('CATALOG_MANAGE')")
    @PutMapping("/trims/{id}")
    public ResponseEntity<TrimDetailResponseDto> updateTrim(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @PathVariable Long id,
            @Valid @RequestBody TrimRequestDto dto) {
        return ResponseEntity.ok(vehicleMapper.toTrimDetailDto(catalogAdminService.updateTrim(actor.id(), id, dto)));
    }

    /** DELETE /api/admin/catalog/trims/{id} */
    @PreAuthorize("hasAuthority('CATALOG_MANAGE')")
    @DeleteMapping("/trims/{id}")
    public ResponseEntity<Void> deleteTrim(@AuthenticationPrincipal AuthenticatedUser actor, @PathVariable Long id) {
        catalogAdminService.deleteTrim(actor.id(), id);
        return ResponseEntity.noContent().build();
    }
}
