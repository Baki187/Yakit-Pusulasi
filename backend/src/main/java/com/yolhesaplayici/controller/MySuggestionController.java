package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.VehicleSuggestionResponseDto;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.service.VehicleSuggestionService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/me/suggestions")
@RequiredArgsConstructor
public class MySuggestionController {

    private final VehicleSuggestionService suggestionService;

    /** GET /api/me/suggestions */
    @PreAuthorize("hasAuthority('SUGGESTION_CREATE')")
    @GetMapping
    public ResponseEntity<List<VehicleSuggestionResponseDto>> list(@AuthenticationPrincipal AuthenticatedUser user) {
        return ResponseEntity.ok(suggestionService.listOwn(user.id()));
    }
}
