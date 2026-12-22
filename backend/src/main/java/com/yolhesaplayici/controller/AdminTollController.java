package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.AdminTollPointDto;
import com.yolhesaplayici.dto.AdminTollRoadDto;
import com.yolhesaplayici.dto.AdminTollsResponseDto;
import com.yolhesaplayici.dto.TollPointRequestDto;
import com.yolhesaplayici.dto.TollRoadRequestDto;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.TollAdminService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/tolls")
@RequiredArgsConstructor
public class AdminTollController {

    private final TollAdminService tollAdminService;

    /** GET /api/admin/tolls */
    @PreAuthorize("hasAuthority('TOLL_EDIT')")
    @GetMapping
    public ResponseEntity<AdminTollsResponseDto> list() {
        return ResponseEntity.ok(tollAdminService.list());
    }

    /** POST /api/admin/tolls/points */
    @PreAuthorize("hasAuthority('TOLL_EDIT')")
    @PostMapping("/points")
    public ResponseEntity<AdminTollPointDto> createPoint(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @Valid @RequestBody TollPointRequestDto dto) {
        return ResponseEntity.status(HttpStatus.CREATED).body(tollAdminService.createPoint(actor.id(), dto));
    }

    /** PUT /api/admin/tolls/points/{id} */
    @PreAuthorize("hasAuthority('TOLL_EDIT')")
    @PutMapping("/points/{id}")
    public ResponseEntity<AdminTollPointDto> updatePoint(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @PathVariable Long id,
            @Valid @RequestBody TollPointRequestDto dto) {
        return ResponseEntity.ok(tollAdminService.updatePoint(actor.id(), id, dto));
    }

    /** DELETE /api/admin/tolls/points/{id} */
    @PreAuthorize("hasAuthority('TOLL_EDIT')")
    @DeleteMapping("/points/{id}")
    public ResponseEntity<Void> deletePoint(@AuthenticationPrincipal AuthenticatedUser actor, @PathVariable Long id) {
        tollAdminService.deactivatePoint(actor.id(), id);
        return ResponseEntity.noContent().build();
    }

    /** POST /api/admin/tolls/roads */
    @PreAuthorize("hasAuthority('TOLL_EDIT')")
    @PostMapping("/roads")
    public ResponseEntity<AdminTollRoadDto> createRoad(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @Valid @RequestBody TollRoadRequestDto dto) {
        return ResponseEntity.status(HttpStatus.CREATED).body(tollAdminService.createRoad(actor.id(), dto));
    }

    /** PUT /api/admin/tolls/roads/{id} */
    @PreAuthorize("hasAuthority('TOLL_EDIT')")
    @PutMapping("/roads/{id}")
    public ResponseEntity<AdminTollRoadDto> updateRoad(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @PathVariable Long id,
            @Valid @RequestBody TollRoadRequestDto dto) {
        return ResponseEntity.ok(tollAdminService.updateRoad(actor.id(), id, dto));
    }

    /** DELETE /api/admin/tolls/roads/{id} */
    @PreAuthorize("hasAuthority('TOLL_EDIT')")
    @DeleteMapping("/roads/{id}")
    public ResponseEntity<Void> deleteRoad(@AuthenticationPrincipal AuthenticatedUser actor, @PathVariable Long id) {
        tollAdminService.deactivateRoad(actor.id(), id);
        return ResponseEntity.noContent().build();
    }
}
