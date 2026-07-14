package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.FuelPriceResponseDto;
import com.yolhesaplayici.entity.FuelPrice;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import javax.annotation.processing.Generated;
import org.springframework.stereotype.Component;

@Generated(
    value = "org.mapstruct.ap.MappingProcessor",
    date = "2026-07-14T16:01:27+0300",
    comments = "version: 1.5.5.Final, compiler: Eclipse JDT (IDE) 3.46.100.v20260624-0231, environment: Java 21.0.11 (Eclipse Adoptium)"
)
@Component
public class FuelPriceMapperImpl implements FuelPriceMapper {

    @Override
    public FuelPriceResponseDto toDto(FuelPrice entity) {
        if ( entity == null ) {
            return null;
        }

        String fuelType = null;
        BigDecimal priceTl = null;
        LocalDateTime updatedAt = null;

        fuelType = entity.getFuelType();
        priceTl = entity.getPriceTl();
        updatedAt = entity.getUpdatedAt();

        FuelPriceResponseDto fuelPriceResponseDto = new FuelPriceResponseDto( fuelType, priceTl, updatedAt );

        return fuelPriceResponseDto;
    }

    @Override
    public List<FuelPriceResponseDto> toDtoList(List<FuelPrice> entities) {
        if ( entities == null ) {
            return null;
        }

        List<FuelPriceResponseDto> list = new ArrayList<FuelPriceResponseDto>( entities.size() );
        for ( FuelPrice fuelPrice : entities ) {
            list.add( toDto( fuelPrice ) );
        }

        return list;
    }
}
