package com.yolhesaplayici.controller;

import com.yolhesaplayici.service.GeocodingService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/geocode")
@RequiredArgsConstructor
public class GeocodingController {

    private final GeocodingService geocodingService;

    @PreAuthorize("hasAuthority('CALC_RUN')")
    @GetMapping("/search")
    public ResponseEntity<List<Map<String, Object>>> search(@RequestParam String q) {
        return ResponseEntity.ok(geocodingService.search(q));
    }

    @PreAuthorize("hasAuthority('CALC_RUN')")
    @GetMapping("/reverse")
    public ResponseEntity<Map<String, Object>> reverse(
            @RequestParam double lat,
            @RequestParam double lon) {
        return ResponseEntity.ok(geocodingService.reverse(lat, lon));
    }

    @PreAuthorize("hasAuthority('CALC_RUN')")
    @PostMapping("/resolve-shared-link")
    public ResponseEntity<Map<String, Object>> resolveSharedLink(@RequestBody Map<String, String> payload) {
        String url = payload.get("url");
        if (url == null || url.isEmpty()) {
            return ResponseEntity.badRequest().build();
        }
        
        Map<String, Object> result = geocodingService.resolveSharedLink(url);
        if (result.isEmpty()) {
            return ResponseEntity.notFound().build();
        }
        return ResponseEntity.ok(result);
    }
}
