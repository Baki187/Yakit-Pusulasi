package com.yolhesaplayici.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;

import java.util.List;

public record SettingsUpdateRequestDto(
    @NotEmpty(message = "En az bir ayar gönderilmelidir")
    List<@NotNull(message = "Ayar satırı boş olamaz") @Valid SettingUpdateItemDto> settings
) {}
