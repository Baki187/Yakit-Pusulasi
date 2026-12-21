package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.AdminUserDetailDto;
import com.yolhesaplayici.dto.AdminUserSummaryDto;
import com.yolhesaplayici.dto.AssignRoleRequestDto;
import com.yolhesaplayici.dto.PageResponseDto;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.AdminUserService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/users")
@RequiredArgsConstructor
public class AdminUserController {

    private final AdminUserService adminUserService;

    /** GET /api/admin/users */
    @PreAuthorize("hasAuthority('USER_VIEW')")
    @GetMapping
    public ResponseEntity<PageResponseDto<AdminUserSummaryDto>> list(
            @RequestParam(required = false) String q,
            @RequestParam(required = false) String status,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
        return ResponseEntity.ok(adminUserService.list(q, status, page, size));
    }

    /** GET /api/admin/users/{id} */
    @PreAuthorize("hasAuthority('USER_VIEW')")
    @GetMapping("/{id}")
    public ResponseEntity<AdminUserDetailDto> get(@PathVariable Long id) {
        return ResponseEntity.ok(adminUserService.get(id));
    }

    /** PUT /api/admin/users/{id}/block */
    @PreAuthorize("hasAuthority('USER_BLOCK')")
    @PutMapping("/{id}/block")
    public ResponseEntity<AdminUserDetailDto> block(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @PathVariable Long id) {
        return ResponseEntity.ok(adminUserService.block(actor, id));
    }

    /** PUT /api/admin/users/{id}/unblock */
    @PreAuthorize("hasAuthority('USER_BLOCK')")
    @PutMapping("/{id}/unblock")
    public ResponseEntity<AdminUserDetailDto> unblock(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @PathVariable Long id) {
        return ResponseEntity.ok(adminUserService.unblock(actor, id));
    }

    /** PUT /api/admin/users/{id}/role */
    @PreAuthorize("hasAuthority('ROLE_ASSIGN')")
    @PutMapping("/{id}/role")
    public ResponseEntity<AdminUserDetailDto> assignRole(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @PathVariable Long id,
            @Valid @RequestBody AssignRoleRequestDto dto) {
        return ResponseEntity.ok(adminUserService.assignRole(actor, id, dto));
    }
}
