package com.yolhesaplayici.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** Yıl sınırlarını {@code TrimDataValidator} denetler. */
public record CarModelRequestDto(
    @NotBlank(message = "Model adı boş olamaz")
    @Size(max = 150, message = "Model adı en fazla 150 karakter olabilir")
    String name,

    Integer startYear,

    Integer endYear // null = hâlâ üretimde
) {}
