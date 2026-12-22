package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.AppConfigDto;
import com.yolhesaplayici.service.AppSettingsService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/app-config")
@RequiredArgsConstructor
public class AppConfigController {

    private final AppSettingsService appSettingsService;

    /** GET /api/app-config */
    @PreAuthorize("hasAuthority('CATALOG_READ')")
    @GetMapping
    public ResponseEntity<AppConfigDto> getConfig() {
        return ResponseEntity.ok(appSettingsService.getAppConfig());
    }
}
