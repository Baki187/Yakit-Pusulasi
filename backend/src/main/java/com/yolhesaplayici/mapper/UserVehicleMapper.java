package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.UserVehicleRequestDto;
import com.yolhesaplayici.dto.UserVehicleResponseDto;
import com.yolhesaplayici.dto.TrimResponseDto;
import com.yolhesaplayici.entity.UserVehicle;
import com.yolhesaplayici.entity.Trim;
import org.mapstruct.Mapper;
import org.mapstruct.Mapping;
import java.util.List;

@Mapper(componentModel = "spring")
public interface UserVehicleMapper {

    @Mapping(target = "id", ignore = true)
    @Mapping(target = "userId", ignore = true)
    @Mapping(target = "isPrimary", ignore = true)
    @Mapping(target = "createdAt", ignore = true)
    @Mapping(target = "trim.id", source = "trimId")
    UserVehicle toEntity(UserVehicleRequestDto dto);

    UserVehicleResponseDto toResponseDto(UserVehicle entity);

    List<UserVehicleResponseDto> toResponseDtoList(List<UserVehicle> entities);

    @Mapping(target = "modelName", source = "model.name")
    @Mapping(target = "brandName", source = "model.brand.name")
    TrimResponseDto toTrimResponseDto(Trim trim);
}
