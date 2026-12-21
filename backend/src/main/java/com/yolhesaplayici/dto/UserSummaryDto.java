package com.yolhesaplayici.dto;

public record UserSummaryDto(
    Long id,
    String email,
    String displayName,
    String role
) {}
