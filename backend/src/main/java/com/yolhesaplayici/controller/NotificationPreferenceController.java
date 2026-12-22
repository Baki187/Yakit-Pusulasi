package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.NotificationPreferenceDto;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.NotificationService;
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

@RestController
@RequestMapping("/api/me/notification-preferences")
@RequiredArgsConstructor
public class NotificationPreferenceController {

    private final NotificationService notificationService;

    /** GET /api/me/notification-preferences */
    @PreAuthorize("hasAuthority('NOTIFICATION_OWN_READ')")
    @GetMapping
    public ResponseEntity<NotificationPreferenceDto> get(@AuthenticationPrincipal AuthenticatedUser user) {
        return ResponseEntity.ok(notificationService.getPreferences(user.id()));
    }

    /** PUT /api/me/notification-preferences */
    @PreAuthorize("hasAuthority('NOTIFICATION_OWN_READ')")
    @PutMapping
    public ResponseEntity<NotificationPreferenceDto> update(
            @AuthenticationPrincipal AuthenticatedUser user,
            @Valid @RequestBody NotificationPreferenceDto request) {
        return ResponseEntity.ok(notificationService.updatePreferences(user.id(), request));
    }
}
