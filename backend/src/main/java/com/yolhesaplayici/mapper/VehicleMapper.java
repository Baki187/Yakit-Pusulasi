package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.AdminSuggestionDto;
import com.yolhesaplayici.dto.BrandResponseDto;
import com.yolhesaplayici.dto.CarModelResponseDto;
import com.yolhesaplayici.dto.TrimDetailResponseDto;
import com.yolhesaplayici.dto.TrimRequestDto;
import com.yolhesaplayici.dto.VehicleSuggestionRequestDto;
import com.yolhesaplayici.dto.VehicleSuggestionResponseDto;
import com.yolhesaplayici.entity.Brand;
import com.yolhesaplayici.entity.CarModel;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.entity.VehicleSuggestion;
import org.mapstruct.Mapper;
import org.mapstruct.Mapping;
import org.mapstruct.MappingTarget;
import java.util.List;

@Mapper(componentModel = "spring")
public interface VehicleMapper {

    BrandResponseDto toBrandDto(Brand brand);

    List<BrandResponseDto> toBrandDtoList(List<Brand> brands);

    CarModelResponseDto toModelDto(CarModel model);

    List<CarModelResponseDto> toModelDtoList(List<CarModel> models);

    TrimDetailResponseDto toTrimDetailDto(Trim trim);

    List<TrimDetailResponseDto> toTrimDetailDtoList(List<Trim> trims);

    /** Donanım verisini kayda yazar; model, kaynak ve doğrulama bilgisi servisin işidir. */
    @Mapping(target = "id", ignore = true)
    @Mapping(target = "model", ignore = true)
    @Mapping(target = "dataSource", ignore = true)
    @Mapping(target = "verified", ignore = true)
    @Mapping(target = "createdAt", ignore = true)
    void updateTrim(TrimRequestDto dto, @MappingTarget Trim trim);

    @Mapping(target = "consumptionData", source = "consumption")
    @Mapping(target = "id", ignore = true)
    @Mapping(target = "userId", ignore = true)
    @Mapping(target = "status", ignore = true)
    @Mapping(target = "adminNote", ignore = true)
    @Mapping(target = "submittedAt", ignore = true)
    @Mapping(target = "reviewedAt", ignore = true)
    @Mapping(target = "reviewedBy", ignore = true)
    @Mapping(target = "approvedTrimId", ignore = true)
    VehicleSuggestion toEntity(VehicleSuggestionRequestDto dto);

    @Mapping(target = "consumption", source = "consumptionData")
    VehicleSuggestionResponseDto toSuggestionDto(VehicleSuggestion suggestion);

    List<VehicleSuggestionResponseDto> toSuggestionDtoList(List<VehicleSuggestion> suggestions);

    @Mapping(target = "id", source = "suggestion.id")
    @Mapping(target = "status", source = "suggestion.status")
    @Mapping(target = "consumption", source = "suggestion.consumptionData")
    @Mapping(target = "submittedBy", source = "submitter")
    @Mapping(target = "reviewedBy", source = "reviewer")
    AdminSuggestionDto toAdminSuggestionDto(VehicleSuggestion suggestion, User submitter, User reviewer);

    AdminSuggestionDto.UserRef toUserRef(User user);
}
