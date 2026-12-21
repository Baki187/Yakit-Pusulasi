package com.yolhesaplayici.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

/** SUPER_ADMIN uygulama üzerinden atanamaz. */
public record AssignRoleRequestDto(
    @NotBlank(message = "Rol boş olamaz")
    @Pattern(regexp = "USER|ADMIN", message = "Rol 'USER' veya 'ADMIN' olmalıdır")
    String role
) {}
