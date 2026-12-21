package com.yolhesaplayici.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record ApproveSuggestionRequestDto(
    @NotBlank(message = "Marka adı boş olamaz")
    @Size(max = 100, message = "Marka adı en fazla 100 karakter olabilir")
    String brandName,

    @Size(max = 50, message = "Ülke en fazla 50 karakter olabilir")
    String brandCountry, // yalnızca marka yeni oluşturulursa kullanılır

    @NotBlank(message = "Model adı boş olamaz")
    @Size(max = 150, message = "Model adı en fazla 150 karakter olabilir")
    String modelName,

    @NotNull(message = "Donanım bilgisi boş olamaz")
    @Valid
    TrimRequestDto trim,

    @Size(max = 500, message = "Yönetici notu en fazla 500 karakter olabilir")
    String adminNote
) {}
