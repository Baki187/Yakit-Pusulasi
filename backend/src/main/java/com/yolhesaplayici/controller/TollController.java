package com.yolhesaplayici.controller;

import com.yolhesaplayici.dto.TollTariffsResponseDto;
import com.yolhesaplayici.mapper.TollMapper;
import com.yolhesaplayici.service.TollTariffCache;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/tolls")
@RequiredArgsConstructor
public class TollController {

    private final TollTariffCache tollTariffCache;
    private final TollMapper tollMapper;

    /** GET /api/tolls */
    @PreAuthorize("hasAuthority('CATALOG_READ')")
    @GetMapping
    public ResponseEntity<TollTariffsResponseDto> getTariffs() {
        TollTariffCache.Tariffs tariffs = tollTariffCache.get();
        return ResponseEntity.ok(tollMapper.toTariffsDto(tariffs.points(), tariffs.roads()));
    }
}
