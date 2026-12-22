package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.AdminTollPointDto;
import com.yolhesaplayici.dto.AdminTollRoadDto;
import com.yolhesaplayici.dto.AdminTollsResponseDto;
import com.yolhesaplayici.dto.TollPointDto;
import com.yolhesaplayici.dto.TollPointRequestDto;
import com.yolhesaplayici.dto.TollRoadDto;
import com.yolhesaplayici.dto.TollRoadRequestDto;
import com.yolhesaplayici.dto.TollTariffsResponseDto;
import com.yolhesaplayici.entity.TollPoint;
import com.yolhesaplayici.entity.TollRoad;
import com.yolhesaplayici.entity.User;
import org.mapstruct.Mapper;
import org.mapstruct.Mapping;
import org.mapstruct.MappingTarget;
import org.mapstruct.Named;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;

@Mapper(componentModel = "spring")
public interface TollMapper {

    int COORDINATE_SCALE = 6;

    TollTariffsResponseDto toTariffsDto(List<TollPoint> points, List<TollRoad> roads);

    TollPointDto toDto(TollPoint point);

    TollRoadDto toDto(TollRoad road);

    @Mapping(target = "id", source = "point.id")
    @Mapping(target = "updatedAt", source = "point.updatedAt")
    @Mapping(target = "updatedBy", source = "updater")
    AdminTollPointDto toAdminDto(TollPoint point, User updater);

    @Mapping(target = "id", source = "road.id")
    @Mapping(target = "updatedAt", source = "road.updatedAt")
    @Mapping(target = "updatedBy", source = "updater")
    AdminTollRoadDto toAdminDto(TollRoad road, User updater);

    AdminTollsResponseDto.UserRef toUserRef(User user);

    @Mapping(target = "id", ignore = true)
    @Mapping(target = "updatedAt", ignore = true)
    @Mapping(target = "updatedBy", ignore = true)
    @Mapping(target = "latitude", qualifiedByName = "coordinate")
    @Mapping(target = "longitude", qualifiedByName = "coordinate")
    void update(TollPointRequestDto dto, @MappingTarget TollPoint point);

    @Mapping(target = "id", ignore = true)
    @Mapping(target = "updatedAt", ignore = true)
    @Mapping(target = "updatedBy", ignore = true)
    @Mapping(target = "minLat", qualifiedByName = "coordinate")
    @Mapping(target = "maxLat", qualifiedByName = "coordinate")
    @Mapping(target = "minLng", qualifiedByName = "coordinate")
    @Mapping(target = "maxLng", qualifiedByName = "coordinate")
    void update(TollRoadRequestDto dto, @MappingTarget TollRoad road);

    /** Sütun ölçeğine (yaklaşık 10 cm) yuvarlar. */
    @Named("coordinate")
    default BigDecimal toCoordinate(Double degrees) {
        return degrees == null ? null : BigDecimal.valueOf(degrees).setScale(COORDINATE_SCALE, RoundingMode.HALF_UP);
    }
}
