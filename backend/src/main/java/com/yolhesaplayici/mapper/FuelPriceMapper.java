package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.FuelPriceResponseDto;
import com.yolhesaplayici.entity.FuelPrice;
import org.mapstruct.Mapper;
import java.util.List;

@Mapper(componentModel = "spring")
public interface FuelPriceMapper {

    FuelPriceResponseDto toDto(FuelPrice entity);

    List<FuelPriceResponseDto> toDtoList(List<FuelPrice> entities);
}
