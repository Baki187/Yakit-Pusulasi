package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.AdminSuggestionDto;
import com.yolhesaplayici.dto.ApproveSuggestionRequestDto;
import com.yolhesaplayici.dto.PageResponseDto;
import com.yolhesaplayici.dto.RejectSuggestionRequestDto;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.VehicleSuggestionService;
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
@RequestMapping("/api/admin/suggestions")
@RequiredArgsConstructor
public class AdminSuggestionController {

    private final VehicleSuggestionService suggestionService;

    /** GET /api/admin/suggestions */
    @PreAuthorize("hasAuthority('SUGGESTION_REVIEW')")
    @GetMapping
    public ResponseEntity<PageResponseDto<AdminSuggestionDto>> list(
            @RequestParam(defaultValue = "pending") String status,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
        return ResponseEntity.ok(suggestionService.list(status, page, size));
    }

    /** PUT /api/admin/suggestions/{id}/approve */
    @PreAuthorize("hasAuthority('SUGGESTION_REVIEW')")
    @PutMapping("/{id}/approve")
    public ResponseEntity<AdminSuggestionDto> approve(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @PathVariable Long id,
            @Valid @RequestBody ApproveSuggestionRequestDto dto) {
        return ResponseEntity.ok(suggestionService.approve(actor.id(), id, dto));
    }

    /** PUT /api/admin/suggestions/{id}/reject */
    @PreAuthorize("hasAuthority('SUGGESTION_REVIEW')")
    @PutMapping("/{id}/reject")
    public ResponseEntity<AdminSuggestionDto> reject(
            @AuthenticationPrincipal AuthenticatedUser actor,
            @PathVariable Long id,
            @Valid @RequestBody RejectSuggestionRequestDto dto) {
        return ResponseEntity.ok(suggestionService.reject(actor.id(), id, dto));
    }
}
