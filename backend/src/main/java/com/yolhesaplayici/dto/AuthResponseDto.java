package com.yolhesaplayici.dto;

public record AuthResponseDto(
    String accessToken,
    String refreshToken,
    UserSummaryDto user
) {}
