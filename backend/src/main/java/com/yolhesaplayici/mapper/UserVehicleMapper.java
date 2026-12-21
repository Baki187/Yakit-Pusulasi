package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.TrimResponseDto;
import com.yolhesaplayici.dto.UserVehicleRequestDto;
import com.yolhesaplayici.dto.UserVehicleResponseDto;
import com.yolhesaplayici.dto.UserVehicleUpdateRequestDto;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.UserVehicle;
import com.yolhesaplayici.service.ConsumptionResolver.EffectiveConsumption;
import org.mapstruct.Mapper;
import org.mapstruct.Mapping;

@Mapper(componentModel = "spring")
public interface UserVehicleMapper {

    @Mapping(target = "id", ignore = true)
    @Mapping(target = "userId", ignore = true)
    @Mapping(target = "isPrimary", ignore = true)
    @Mapping(target = "createdAt", ignore = true)
    @Mapping(target = "trim.id", source = "trimId")
    UserVehicle toEntity(UserVehicleRequestDto dto);

    @Mapping(target = "id", ignore = true)
    @Mapping(target = "userId", ignore = true)
    @Mapping(target = "isPrimary", ignore = true)
    @Mapping(target = "createdAt", ignore = true)
    @Mapping(target = "trim", ignore = true)
    UserVehicle toEntity(UserVehicleUpdateRequestDto dto);

    @Mapping(target = "effectiveConsumptionCityL100km", source = "effective.city")
    @Mapping(target = "effectiveConsumptionHighwayL100km", source = "effective.highway")
    UserVehicleResponseDto toResponseDto(UserVehicle vehicle, EffectiveConsumption effective);

    @Mapping(target = "modelName", source = "model.name")
    @Mapping(target = "brandName", source = "model.brand.name")
    TrimResponseDto toTrimResponseDto(Trim trim);
}
