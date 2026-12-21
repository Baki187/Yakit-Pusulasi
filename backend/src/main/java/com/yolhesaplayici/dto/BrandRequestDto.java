package com.yolhesaplayici.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record BrandRequestDto(
    @NotBlank(message = "Marka adı boş olamaz")
    @Size(max = 100, message = "Marka adı en fazla 100 karakter olabilir")
    String name,

    @Size(max = 50, message = "Ülke en fazla 50 karakter olabilir")
    String country
) {}
