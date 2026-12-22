package com.yolhesaplayici.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record ResolveLinkRequestDto(
    @NotBlank(message = "Bağlantı boş olamaz")
    @Size(max = 2000, message = "Bağlantı en fazla 2000 karakter olabilir")
    String url
) {}
