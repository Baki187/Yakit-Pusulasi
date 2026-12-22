package com.yolhesaplayici.dto;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.LocalDate;

public record TollPointRequestDto(
    @NotBlank(message = "Ad boş olamaz")
    @Size(max = 100, message = "Ad en fazla 100 karakter olabilir")
    String name,

    @NotNull(message = "Tür boş olamaz")
    @Pattern(regexp = "bridge|tunnel", message = "Tür 'bridge' veya 'tunnel' olmalıdır")
    String type,

    @NotNull(message = "Enlem boş olamaz")
    @DecimalMin(value = "-90", message = "Enlem -90 ile 90 arasında olmalıdır")
    @DecimalMax(value = "90", message = "Enlem -90 ile 90 arasında olmalıdır")
    Double latitude,

    @NotNull(message = "Boylam boş olamaz")
    @DecimalMin(value = "-180", message = "Boylam -180 ile 180 arasında olmalıdır")
    @DecimalMax(value = "180", message = "Boylam -180 ile 180 arasında olmalıdır")
    Double longitude,

    @NotNull(message = "Tespit yarıçapı boş olamaz")
    @Min(value = 50, message = "Tespit yarıçapı en az 50 m olmalıdır")
    @Max(value = 2000, message = "Tespit yarıçapı en fazla 2000 m olabilir")
    Integer detectionRadiusM,

    @NotNull(message = "Ücret boş olamaz")
    @PositiveOrZero(message = "Ücret negatif olamaz")
    @DecimalMax(value = "100000", message = "Ücret en fazla 100000 olabilir")
    @Digits(integer = 6, fraction = 2, message = "Ücret en fazla 2 ondalık basamak içerebilir")
    BigDecimal priceTl,

    @NotNull(message = "Tarife tarihi boş olamaz")
    LocalDate tariffDate,

    @NotNull(message = "Aktiflik bilgisi boş olamaz")
    Boolean active
) {
    public TollPointRequestDto {
        name = name == null ? null : name.strip();
    }
}
