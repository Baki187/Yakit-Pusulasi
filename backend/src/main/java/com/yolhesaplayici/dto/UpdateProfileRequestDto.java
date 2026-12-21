package com.yolhesaplayici.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record UpdateProfileRequestDto(
    @NotBlank(message = "Görünen ad boş olamaz")
    @Size(max = 80, message = "Görünen ad en fazla 80 karakter olabilir")
    String displayName
) {}
