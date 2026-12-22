package com.yolhesaplayici.dto;

import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.LocalDate;

/** Eşleme alanlarından birinin dolu olması ve sınırların sırası {@code TollAdminService}'te denetlenir. */
public record TollRoadRequestDto(
    @NotBlank(message = "Ad boş olamaz")
    @Size(max = 100, message = "Ad en fazla 100 karakter olabilir")
    String name,

    @Size(max = 30, message = "Yol kodu en fazla 30 karakter olabilir")
    String roadRef,

    @Size(min = 3, max = 100, message = "Ad kalıbı 3 ile 100 karakter arasında olmalıdır")
    String namePattern,

    @NotNull(message = "Tam parkur ücreti boş olamaz")
    @PositiveOrZero(message = "Tam parkur ücreti negatif olamaz")
    @DecimalMax(value = "100000", message = "Tam parkur ücreti en fazla 100000 olabilir")
    @Digits(integer = 6, fraction = 2, message = "Tam parkur ücreti en fazla 2 ondalık basamak içerebilir")
    BigDecimal fullPriceTl,

    @NotNull(message = "Uzunluk boş olamaz")
    @DecimalMin(value = "2", message = "Uzunluk en az 2 km olmalıdır")
    @DecimalMax(value = "2000", message = "Uzunluk en fazla 2000 km olabilir")
    @Digits(integer = 4, fraction = 1, message = "Uzunluk en fazla 1 ondalık basamak içerebilir")
    BigDecimal lengthKm,

    @DecimalMin(value = "-90", message = "Enlem -90 ile 90 arasında olmalıdır")
    @DecimalMax(value = "90", message = "Enlem -90 ile 90 arasında olmalıdır")
    Double minLat,

    @DecimalMin(value = "-90", message = "Enlem -90 ile 90 arasında olmalıdır")
    @DecimalMax(value = "90", message = "Enlem -90 ile 90 arasında olmalıdır")
    Double maxLat,

    @DecimalMin(value = "-180", message = "Boylam -180 ile 180 arasında olmalıdır")
    @DecimalMax(value = "180", message = "Boylam -180 ile 180 arasında olmalıdır")
    Double minLng,

    @DecimalMin(value = "-180", message = "Boylam -180 ile 180 arasında olmalıdır")
    @DecimalMax(value = "180", message = "Boylam -180 ile 180 arasında olmalıdır")
    Double maxLng,

    @NotNull(message = "Tarife tarihi boş olamaz")
    LocalDate tariffDate,

    @NotNull(message = "Aktiflik bilgisi boş olamaz")
    Boolean active
) {
    /** Boş metin gönderilmemiş sayılır. */
    public TollRoadRequestDto {
        name = name == null ? null : name.strip();
        roadRef = blankToNull(roadRef);
        namePattern = blankToNull(namePattern);
    }

    private static String blankToNull(String value) {
        return value == null || value.isBlank() ? null : value.strip();
    }
}
