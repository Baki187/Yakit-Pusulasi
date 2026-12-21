package com.yolhesaplayici.dto;

import com.yolhesaplayici.service.PasswordPolicy;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/** Mevcut parolada biçim kuralı bilerek yoktur: kurala uymayan yanlış parola da deneme sayılır. */
public record ChangePasswordRequestDto(
    @NotBlank(message = "Mevcut parola boş olamaz")
    @Size(max = 200, message = "Parola en fazla 200 karakter olabilir")
    String currentPassword,

    @NotBlank(message = "Yeni parola boş olamaz")
    @Size(min = PasswordPolicy.MIN_LENGTH, max = PasswordPolicy.MAX_LENGTH, message = PasswordPolicy.LENGTH_MESSAGE)
    @Pattern(regexp = PasswordPolicy.PATTERN, message = PasswordPolicy.PATTERN_MESSAGE)
    String newPassword
) {}
