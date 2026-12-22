package com.yolhesaplayici.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.List;

public record RouteCostRequestDto(
    @NotNull(message = "Başlangıç noktası boş olamaz")
    @Valid
    GeoPointDto origin,

    @Size(max = 8, message = "En fazla 8 ara durak eklenebilir")
    List<@NotNull(message = "Ara durak boş olamaz") @Valid GeoPointDto> stops,

    @NotNull(message = "Varış noktası boş olamaz")
    @Valid
    GeoPointDto destination,

    @NotNull(message = "Araç boş olamaz")
    @Valid
    VehicleInputDto vehicle,

    Boolean roundTrip,

    @Min(value = 1, message = "Kişi sayısı 1-9 arasında olmalıdır")
    @Max(value = 9, message = "Kişi sayısı 1-9 arasında olmalıdır")
    Integer passengerCount
) {
    /** Gönderilmeyen isteğe bağlı alanların varsayılanları */
    public RouteCostRequestDto {
        stops = stops == null ? List.of() : stops;
        roundTrip = roundTrip != null && roundTrip;
        passengerCount = passengerCount == null ? 1 : passengerCount;
    }
}
