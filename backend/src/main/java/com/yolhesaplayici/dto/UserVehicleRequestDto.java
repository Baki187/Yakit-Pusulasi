package com.yolhesaplayici.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.math.BigDecimal;

public record UserVehicleRequestDto(
    @NotNull(message = "Trim ID boş olamaz")
    Long trimId,

    String nickname,

    @NotBlank(message = "Aktif yakıt türü boş olamaz")
    String activeFuelType,

    BigDecimal customFuelPrice
) {}
