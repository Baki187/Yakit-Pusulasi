package com.yolhesaplayici.dto;

import com.yolhesaplayici.service.PasswordPolicy;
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
    @Size(min = PasswordPolicy.MIN_LENGTH, max = PasswordPolicy.MAX_LENGTH, message = PasswordPolicy.LENGTH_MESSAGE)
    @Pattern(regexp = PasswordPolicy.PATTERN, message = PasswordPolicy.PATTERN_MESSAGE)
    String password,

    @NotBlank(message = "Görünen ad boş olamaz")
    @Size(min = 2, max = 80, message = "Görünen ad 2-80 karakter olmalıdır")
    String displayName
) {}
