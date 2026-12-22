package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.NotificationResponseDto;
import com.yolhesaplayici.dto.PageResponseDto;
import com.yolhesaplayici.dto.UnreadCountResponseDto;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.NotificationService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me/notifications")
@RequiredArgsConstructor
public class NotificationController {

    private final NotificationService notificationService;

    /** GET /api/me/notifications */
    @PreAuthorize("hasAuthority('NOTIFICATION_OWN_READ')")
    @GetMapping
    public ResponseEntity<PageResponseDto<NotificationResponseDto>> list(
            @AuthenticationPrincipal AuthenticatedUser user,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
        return ResponseEntity.ok(notificationService.list(user.id(), page, size));
    }

    /** GET /api/me/notifications/unread-count */
    @PreAuthorize("hasAuthority('NOTIFICATION_OWN_READ')")
    @GetMapping("/unread-count")
    public ResponseEntity<UnreadCountResponseDto> unreadCount(@AuthenticationPrincipal AuthenticatedUser user) {
        return ResponseEntity.ok(notificationService.unreadCount(user.id()));
    }

    /** PATCH /api/me/notifications/{id}/read */
    @PreAuthorize("hasAuthority('NOTIFICATION_OWN_READ')")
    @PatchMapping("/{id}/read")
    public ResponseEntity<NotificationResponseDto> markRead(
            @AuthenticationPrincipal AuthenticatedUser user,
            @PathVariable Long id) {
        return ResponseEntity.ok(notificationService.markRead(user.id(), id));
    }

    /** PATCH /api/me/notifications/read-all */
    @PreAuthorize("hasAuthority('NOTIFICATION_OWN_READ')")
    @PatchMapping("/read-all")
    public ResponseEntity<Void> markAllRead(@AuthenticationPrincipal AuthenticatedUser user) {
        notificationService.markAllRead(user.id());
        return ResponseEntity.noContent().build();
    }

    /** DELETE /api/me/notifications/{id} */
    @PreAuthorize("hasAuthority('NOTIFICATION_OWN_READ')")
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(
            @AuthenticationPrincipal AuthenticatedUser user,
            @PathVariable Long id) {
        notificationService.delete(user.id(), id);
        return ResponseEntity.noContent().build();
    }
}
