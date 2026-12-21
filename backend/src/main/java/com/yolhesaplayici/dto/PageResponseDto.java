package com.yolhesaplayici.dto;

import org.springframework.data.domain.Page;

import java.util.List;

/** Sayfalı yanıtların standart gövdesi */
public record PageResponseDto<T>(
    List<T> content,
    int page,
    int size,
    long totalElements,
    int totalPages
) {
    public static <T> PageResponseDto<T> of(Page<T> page) {
        return new PageResponseDto<>(page.getContent(), page.getNumber(), page.getSize(),
                page.getTotalElements(), page.getTotalPages());
    }
}
