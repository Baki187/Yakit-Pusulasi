package com.yolhesaplayici.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.List;

public record SavedRouteRequestDto(
    @NotBlank(message = "Rota adı boş olamaz")
    @Size(max = 100, message = "Rota adı en fazla 100 karakter olabilir")
    String name,

    @NotNull(message = "Başlangıç noktası boş olamaz")
    @Valid
    @LabelRequired
    GeoPointDto origin,

    @Size(max = 8, message = "En fazla 8 ara durak eklenebilir")
    List<@NotNull(message = "Ara durak boş olamaz") @Valid @LabelRequired GeoPointDto> stops,

    @NotNull(message = "Varış noktası boş olamaz")
    @Valid
    @LabelRequired
    GeoPointDto destination,

    Long userVehicleId,

    Boolean roundTrip,

    @Min(value = 1, message = "Kişi sayısı 1-9 arasında olmalıdır")
    @Max(value = 9, message = "Kişi sayısı 1-9 arasında olmalıdır")
    Integer passengerCount,

    @Min(value = 1, message = "Haftalık gün sayısı 1-7 arasında olmalıdır")
    @Max(value = 7, message = "Haftalık gün sayısı 1-7 arasında olmalıdır")
    Integer daysPerWeek
) {
    /** Ad kırpılır; gönderilmeyen isteğe bağlı alanlar varsayılan değeri alır. */
    public SavedRouteRequestDto {
        name = name == null ? null : name.strip();
        stops = stops == null ? List.of() : stops;
        roundTrip = roundTrip != null && roundTrip;
        passengerCount = passengerCount == null ? 1 : passengerCount;
    }
}
