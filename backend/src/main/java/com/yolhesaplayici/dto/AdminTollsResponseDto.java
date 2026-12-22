package com.yolhesaplayici.dto;

import java.util.List;

/** Pasifler dahil bütün tarifeler, ada göre sıralı */
public record AdminTollsResponseDto(
    List<AdminTollPointDto> points,
    List<AdminTollRoadDto> roads
) {
    /** Tarifeyi son güncelleyen; e-posta bilerek yoktur. */
    public record UserRef(Long id, String displayName) {}
}
