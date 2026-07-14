package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.BrandResponseDto;
import com.yolhesaplayici.dto.CarModelResponseDto;
import com.yolhesaplayici.dto.TrimDetailResponseDto;
import com.yolhesaplayici.dto.VehicleSuggestionRequestDto;
import com.yolhesaplayici.dto.VehicleSuggestionResponseDto;
import com.yolhesaplayici.entity.Brand;
import com.yolhesaplayici.entity.CarModel;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.VehicleSuggestion;
import org.mapstruct.Mapper;
import org.mapstruct.Mapping;
import java.util.List;

@Mapper(componentModel = "spring")
public interface VehicleMapper {

    BrandResponseDto toBrandDto(Brand brand);

    List<BrandResponseDto> toBrandDtoList(List<Brand> brands);

    CarModelResponseDto toModelDto(CarModel model);

    List<CarModelResponseDto> toModelDtoList(List<CarModel> models);

    TrimDetailResponseDto toTrimDetailDto(Trim trim);

    List<TrimDetailResponseDto> toTrimDetailDtoList(List<Trim> trims);

    @Mapping(target = "id", ignore = true)
    @Mapping(target = "userId", ignore = true)
    @Mapping(target = "status", ignore = true)
    @Mapping(target = "adminNote", ignore = true)
    @Mapping(target = "submittedAt", ignore = true)
    @Mapping(target = "reviewedAt", ignore = true)
    VehicleSuggestion toEntity(VehicleSuggestionRequestDto dto);

    VehicleSuggestionResponseDto toSuggestionDto(VehicleSuggestion suggestion);

    List<VehicleSuggestionResponseDto> toSuggestionDtoList(List<VehicleSuggestion> suggestions);
}
