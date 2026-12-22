package com.yolhesaplayici.dto;

import java.util.List;

/** Aktif tarifeler, ada göre sıralı */
public record TollTariffsResponseDto(
    List<TollPointDto> points,
    List<TollRoadDto> roads
) {}
