package com.yolhesaplayici.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** Parola biçim kuralı bilerek yoktur: kurala uymayan yanlış parola da 401 döner ve deneme sayılır. */
public record LoginRequestDto(
    @NotBlank(message = "E-posta boş olamaz")
    @Email(message = "Geçerli bir e-posta adresi girilmelidir")
    @Size(max = 254, message = "E-posta en fazla 254 karakter olabilir")
    String email,

    @NotBlank(message = "Parola boş olamaz")
    @Size(max = 200, message = "Parola en fazla 200 karakter olabilir")
    String password
) {}
