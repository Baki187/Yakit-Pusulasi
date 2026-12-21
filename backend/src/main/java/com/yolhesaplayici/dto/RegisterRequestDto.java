package com.yolhesaplayici.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record RegisterRequestDto(
    @NotBlank(message = "E-posta boş olamaz")
    @Email(message = "Geçerli bir e-posta adresi girilmelidir")
    @Size(max = 254, message = "E-posta en fazla 254 karakter olabilir")
    String email,

    @NotBlank(message = "Parola boş olamaz")
    @Size(min = 8, max = 72, message = "Parola 8-72 karakter olmalıdır")
    @Pattern(regexp = "(?s)(?=.*\\p{L})(?=.*\\d).*", message = "Parola en az bir harf ve bir rakam içermelidir")
    String password,

    @NotBlank(message = "Görünen ad boş olamaz")
    @Size(min = 2, max = 80, message = "Görünen ad 2-80 karakter olmalıdır")
    String displayName
) {}
