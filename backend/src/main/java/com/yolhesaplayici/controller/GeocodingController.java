package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.GeocodeResultDto;
import com.yolhesaplayici.dto.ResolveLinkRequestDto;
import com.yolhesaplayici.service.GeocodingService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/geocode")
@RequiredArgsConstructor
public class GeocodingController {

    private final GeocodingService geocodingService;

    /** GET /api/geocode/search?q=&lang= */
    @PreAuthorize("hasAuthority('CALC_RUN')")
    @GetMapping("/search")
    public ResponseEntity<List<GeocodeResultDto>> search(@RequestParam String q,
                                                         @RequestParam(required = false) String lang) {
        return ResponseEntity.ok(geocodingService.search(q, lang));
    }

    /** GET /api/geocode/reverse?lat=&lon=&lang= */
    @PreAuthorize("hasAuthority('CALC_RUN')")
    @GetMapping("/reverse")
    public ResponseEntity<GeocodeResultDto> reverse(@RequestParam double lat,
                                                    @RequestParam double lon,
                                                    @RequestParam(required = false) String lang) {
        return ResponseEntity.ok(geocodingService.reverse(lat, lon, lang));
    }

    /** POST /api/geocode/resolve-shared-link */
    @PreAuthorize("hasAuthority('CALC_RUN')")
    @PostMapping("/resolve-shared-link")
    public ResponseEntity<GeocodeResultDto> resolveSharedLink(@Valid @RequestBody ResolveLinkRequestDto request) {
        return ResponseEntity.ok(geocodingService.resolveSharedLink(request.url()));
    }
}
