package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.FuelPriceResponseDto;
import com.yolhesaplayici.entity.FuelPrice;
import com.yolhesaplayici.service.FuelPriceService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.List;

/** FuelPrice → DTO. "stale" alanı FuelPriceService'teki yaş kuralından hesaplanır. */
@Component
@RequiredArgsConstructor
public class FuelPriceMapper {

    private final FuelPriceService fuelPriceService;

    public FuelPriceResponseDto toDto(FuelPrice entity) {
        if (entity == null) return null;
        return new FuelPriceResponseDto(
                entity.getFuelType(),
                entity.getPriceTl(),
                entity.getUpdatedAt(),
                fuelPriceService.isStale(entity));
    }

    public List<FuelPriceResponseDto> toDtoList(List<FuelPrice> entities) {
        return entities.stream().map(this::toDto).toList();
    }
}
