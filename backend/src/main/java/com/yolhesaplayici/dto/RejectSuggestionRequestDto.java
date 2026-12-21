package com.yolhesaplayici.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record RejectSuggestionRequestDto(
    @NotBlank(message = "Ret için yönetici notu zorunludur")
    @Size(max = 500, message = "Yönetici notu en fazla 500 karakter olabilir")
    String adminNote
) {}
