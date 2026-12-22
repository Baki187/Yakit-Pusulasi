package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.AdminSettingDto;
import com.yolhesaplayici.dto.SettingsUpdateRequestDto;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.AppSettingsService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/admin/settings")
@RequiredArgsConstructor
public class AdminSettingsController {

    private final AppSettingsService appSettingsService;

    /** GET /api/admin/settings */
    @PreAuthorize("hasAuthority('SETTINGS_EDIT')")
    @GetMapping
    public ResponseEntity<List<AdminSettingDto>> list() {
        return ResponseEntity.ok(appSettingsService.list());
    }

    /** PUT /api/admin/settings */
    @PreAuthorize("hasAuthority('SETTINGS_EDIT')")
    @PutMapping
    public ResponseEntity<List<AdminSettingDto>> update(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @Valid @RequestBody SettingsUpdateRequestDto dto) {
        return ResponseEntity.ok(appSettingsService.update(actor.id(), dto.settings()));
    }
}
