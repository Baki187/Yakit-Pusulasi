package com.yolhesaplayici.dto;

import java.util.List;

/** {@code permissions} alfabetik sıralıdır. */
public record MeResponseDto(
    Long id,
    String email,
    String displayName,
    String preferredLanguage,
    String routeRetention,
    String role,
    List<String> permissions
) {}
