package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.AdminStatsDto;
import com.yolhesaplayici.service.AdminStatsService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/stats")
@RequiredArgsConstructor
public class AdminStatsController {

    private final AdminStatsService adminStatsService;

    /** GET /api/admin/stats */
    @PreAuthorize("hasAuthority('STATS_VIEW')")
    @GetMapping
    public ResponseEntity<AdminStatsDto> getStats(@RequestParam(defaultValue = "30") int days) {
        return ResponseEntity.ok(adminStatsService.getStats(days));
    }
}
