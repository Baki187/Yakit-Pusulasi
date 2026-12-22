package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.FuelLogRequestDto;
import com.yolhesaplayici.dto.FuelLogResponseDto;
import com.yolhesaplayici.entity.FuelLog;
import org.mapstruct.Mapper;
import org.mapstruct.Mapping;
import org.mapstruct.MappingTarget;
import org.mapstruct.Named;

import java.math.BigDecimal;
import java.math.RoundingMode;

@Mapper(componentModel = "spring")
public interface FuelLogMapper {

    int UNIT_PRICE_SCALE = 3;

    @Mapping(target = "id", ignore = true)
    @Mapping(target = "userId", ignore = true)
    @Mapping(target = "createdAt", ignore = true)
    void update(FuelLogRequestDto dto, @MappingTarget FuelLog log);

    @Mapping(target = "unit", source = "fuelType", qualifiedByName = "unit")
    @Mapping(target = "unitPriceTl", source = "log", qualifiedByName = "unitPrice")
    FuelLogResponseDto toResponseDto(FuelLog log);

    @Named("unit")
    default String unitOf(String fuelType) {
        return "electric".equals(fuelType) ? "kWh" : "L";
    }

    @Named("unitPrice")
    default BigDecimal unitPriceOf(FuelLog log) {
        return log.getTotalCostTl().divide(log.getLiters(), UNIT_PRICE_SCALE, RoundingMode.HALF_UP);
    }
}
