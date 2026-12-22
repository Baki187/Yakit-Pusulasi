package com.yolhesaplayici.dto;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** Rota noktası. Loglanmaz; yalnızca kullanıcının kaydettiği rotada saklanır. */
public record GeoPointDto(
    @NotNull(message = "Enlem boş olamaz")
    @DecimalMin(value = "-90", message = "Enlem -90 ile 90 arasında olmalıdır")
    @DecimalMax(value = "90", message = "Enlem -90 ile 90 arasında olmalıdır")
    Double lat,

    @NotNull(message = "Boylam boş olamaz")
    @DecimalMin(value = "-180", message = "Boylam -180 ile 180 arasında olmalıdır")
    @DecimalMax(value = "180", message = "Boylam -180 ile 180 arasında olmalıdır")
    Double lon,

    @Size(max = 200, message = "Etiket en fazla 200 karakter olabilir")
    String label
) {}
