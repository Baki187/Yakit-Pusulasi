package com.yolhesaplayici.dto;

import jakarta.validation.constraints.NotBlank;

public record RefreshRequestDto(
    @NotBlank(message = "Yenileme token'ı boş olamaz")
    String refreshToken
) {}
