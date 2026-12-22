package com.yolhesaplayici.dto;

import java.time.LocalDateTime;

public record AdminSettingDto(
    String key,
    int value,
    int defaultValue,
    int min,
    int max,
    LocalDateTime updatedAt,
    String updatedByName
) {}
