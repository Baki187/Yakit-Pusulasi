package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.AdminFuelPriceDto;
import com.yolhesaplayici.dto.FuelPriceResponseDto;
import com.yolhesaplayici.entity.FuelPrice;
import com.yolhesaplayici.entity.User;
import org.mapstruct.Mapper;
import org.mapstruct.Mapping;
import org.mapstruct.Named;

@Mapper(componentModel = "spring")
public interface FuelPriceMapper {

    @Mapping(target = "unit", source = "price.fuelType", qualifiedByName = "unit")
    FuelPriceResponseDto toDto(FuelPrice price, boolean stale);

    @Mapping(target = "unit", source = "price.fuelType", qualifiedByName = "unit")
    @Mapping(target = "updatedAt", source = "price.updatedAt")
    @Mapping(target = "updatedBy", source = "updater")
    AdminFuelPriceDto toAdminDto(FuelPrice price, boolean stale, User updater);

    AdminFuelPriceDto.UserRef toUserRef(User user);

    /** {@code @Named} olmasaydı MapStruct bu dönüşümü bütün metin alanlarına uygulardı. */
    @Named("unit")
    default String unitOf(String fuelType) {
        return "electric".equals(fuelType) ? "kWh" : "L";
    }
}
