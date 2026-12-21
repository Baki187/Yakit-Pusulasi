package com.yolhesaplayici.dto;

import jakarta.validation.constraints.NotBlank;

public record LogoutRequestDto(
    @NotBlank(message = "Yenileme token'ı boş olamaz")
    String refreshToken
) {}
