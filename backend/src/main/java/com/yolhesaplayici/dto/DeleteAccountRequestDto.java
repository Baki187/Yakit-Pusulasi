package com.yolhesaplayici.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record DeleteAccountRequestDto(
    @NotBlank(message = "Parola boş olamaz")
    @Size(max = 200, message = "Parola en fazla 200 karakter olabilir")
    String password
) {}
