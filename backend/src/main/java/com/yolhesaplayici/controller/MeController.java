package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.AuthResponseDto;
import com.yolhesaplayici.dto.ChangePasswordRequestDto;
import com.yolhesaplayici.dto.DeleteAccountRequestDto;
import com.yolhesaplayici.dto.MeResponseDto;
import com.yolhesaplayici.dto.UpdateProfileRequestDto;
import com.yolhesaplayici.dto.UpdateSettingsRequestDto;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.UserService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/me")
@RequiredArgsConstructor
public class MeController {

    private final UserService userService;

    /** GET /api/me */
    @PreAuthorize("hasAuthority('PROFILE_OWN_MANAGE')")
    @GetMapping
    public ResponseEntity<MeResponseDto> getMe(@AuthenticationPrincipal AuthenticatedUser user) {
        return ResponseEntity.ok(userService.getMe(user.id()));
    }

    /** PUT /api/me */
    @PreAuthorize("hasAuthority('PROFILE_OWN_MANAGE')")
    @PutMapping
    public ResponseEntity<MeResponseDto> updateProfile(
            @AuthenticationPrincipal AuthenticatedUser user,
            @Valid @RequestBody UpdateProfileRequestDto dto) {
        return ResponseEntity.ok(userService.updateProfile(user.id(), dto));
    }

    /** PUT /api/me/password */
    @PreAuthorize("hasAuthority('PROFILE_OWN_MANAGE')")
    @PutMapping("/password")
    public ResponseEntity<AuthResponseDto> changePassword(
            @AuthenticationPrincipal AuthenticatedUser user,
            @Valid @RequestBody ChangePasswordRequestDto dto) {
        return ResponseEntity.ok(userService.changePassword(user.id(), dto));
    }

    /** PUT /api/me/settings */
    @PreAuthorize("hasAuthority('PROFILE_OWN_MANAGE')")
    @PutMapping("/settings")
    public ResponseEntity<MeResponseDto> updateSettings(
            @AuthenticationPrincipal AuthenticatedUser user,
            @Valid @RequestBody UpdateSettingsRequestDto dto) {
        return ResponseEntity.ok(userService.updateSettings(user.id(), dto));
    }

    /** DELETE /api/me */
    @PreAuthorize("hasAuthority('PROFILE_OWN_MANAGE')")
    @DeleteMapping
    public ResponseEntity<Void> deleteAccount(
            @AuthenticationPrincipal AuthenticatedUser user,
            @Valid @RequestBody DeleteAccountRequestDto dto) {
        userService.deleteAccount(user.id(), dto);
        return ResponseEntity.noContent().build();
    }
}
