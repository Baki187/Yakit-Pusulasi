package com.yolhesaplayici.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record VehicleSuggestionRequestDto(
    @NotBlank(message = "Marka adı boş olamaz")
    @Size(max = 100, message = "Marka adı en fazla 100 karakter olabilir")
    String brandName,

    @NotBlank(message = "Model adı boş olamaz")
    @Size(max = 150, message = "Model adı en fazla 150 karakter olabilir")
    String modelName,

    Integer year,

    @Size(max = 500, message = "Motor bilgisi en fazla 500 karakter olabilir")
    String engineInfo,

    @Pattern(regexp = "diesel|petrol|electric|phev|hev",
            message = "Yakıt türü 'diesel', 'petrol', 'electric', 'phev' veya 'hev' olmalıdır")
    String fuelType,

    @Valid
    SuggestedConsumptionDto consumption
) {}
