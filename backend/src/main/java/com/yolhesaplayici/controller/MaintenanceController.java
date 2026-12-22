package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.MaintenanceResultDto;
import com.yolhesaplayici.service.MaintenanceService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** Dış zamanlayıcının çağırdığı bakım ucu. Kullanıcı yetkisiyle değil, MaintenanceTokenFilter ile korunur. */
@RestController
@RequestMapping("/api/internal/maintenance")
@RequiredArgsConstructor
public class MaintenanceController {

    private final MaintenanceService maintenanceService;

    /** POST /api/internal/maintenance/cleanup */
    @PostMapping("/cleanup")
    public ResponseEntity<MaintenanceResultDto> cleanup() {
        return ResponseEntity.ok(maintenanceService.runCleanup());
    }
}
