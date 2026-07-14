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
import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import javax.annotation.processing.Generated;
import org.springframework.stereotype.Component;

@Generated(
    value = "org.mapstruct.ap.MappingProcessor",
    date = "2026-07-14T17:02:07+0300",
    comments = "version: 1.5.5.Final, compiler: Eclipse JDT (IDE) 3.46.100.v20260624-0231, environment: Java 21.0.11 (Eclipse Adoptium)"
)
@Component
public class VehicleMapperImpl implements VehicleMapper {

    @Override
    public BrandResponseDto toBrandDto(Brand brand) {
        if ( brand == null ) {
            return null;
        }

        Long id = null;
        String name = null;
        String country = null;

        id = brand.getId();
        name = brand.getName();
        country = brand.getCountry();

        BrandResponseDto brandResponseDto = new BrandResponseDto( id, name, country );

        return brandResponseDto;
    }

    @Override
    public List<BrandResponseDto> toBrandDtoList(List<Brand> brands) {
        if ( brands == null ) {
            return null;
        }

        List<BrandResponseDto> list = new ArrayList<BrandResponseDto>( brands.size() );
        for ( Brand brand : brands ) {
            list.add( toBrandDto( brand ) );
        }

        return list;
    }

    @Override
    public CarModelResponseDto toModelDto(CarModel model) {
        if ( model == null ) {
            return null;
        }

        Long id = null;
        String name = null;
        Integer startYear = null;
        Integer endYear = null;

        id = model.getId();
        name = model.getName();
        startYear = model.getStartYear();
        endYear = model.getEndYear();

        CarModelResponseDto carModelResponseDto = new CarModelResponseDto( id, name, startYear, endYear );

        return carModelResponseDto;
    }

    @Override
    public List<CarModelResponseDto> toModelDtoList(List<CarModel> models) {
        if ( models == null ) {
            return null;
        }

        List<CarModelResponseDto> list = new ArrayList<CarModelResponseDto>( models.size() );
        for ( CarModel carModel : models ) {
            list.add( toModelDto( carModel ) );
        }

        return list;
    }

    @Override
    public TrimDetailResponseDto toTrimDetailDto(Trim trim) {
        if ( trim == null ) {
            return null;
        }

        Long id = null;
        String trimName = null;
        Integer year = null;
        Integer engineDisplacementCc = null;
        Integer enginePowerHp = null;
        String engineFuelType = null;
        BigDecimal consumptionCityL100km = null;
        BigDecimal consumptionHighwayL100km = null;
        Integer electricRangeKm = null;

        id = trim.getId();
        trimName = trim.getTrimName();
        year = trim.getYear();
        engineDisplacementCc = trim.getEngineDisplacementCc();
        enginePowerHp = trim.getEnginePowerHp();
        engineFuelType = trim.getEngineFuelType();
        consumptionCityL100km = trim.getConsumptionCityL100km();
        consumptionHighwayL100km = trim.getConsumptionHighwayL100km();
        electricRangeKm = trim.getElectricRangeKm();

        TrimDetailResponseDto trimDetailResponseDto = new TrimDetailResponseDto( id, trimName, year, engineDisplacementCc, enginePowerHp, engineFuelType, consumptionCityL100km, consumptionHighwayL100km, electricRangeKm );

        return trimDetailResponseDto;
    }

    @Override
    public List<TrimDetailResponseDto> toTrimDetailDtoList(List<Trim> trims) {
        if ( trims == null ) {
            return null;
        }

        List<TrimDetailResponseDto> list = new ArrayList<TrimDetailResponseDto>( trims.size() );
        for ( Trim trim : trims ) {
            list.add( toTrimDetailDto( trim ) );
        }

        return list;
    }

    @Override
    public VehicleSuggestion toEntity(VehicleSuggestionRequestDto dto) {
        if ( dto == null ) {
            return null;
        }

        VehicleSuggestion vehicleSuggestion = new VehicleSuggestion();

        vehicleSuggestion.setBrandName( dto.brandName() );
        Map<String, Object> map = dto.consumptionData();
        if ( map != null ) {
            vehicleSuggestion.setConsumptionData( new LinkedHashMap<String, Object>( map ) );
        }
        vehicleSuggestion.setEngineInfo( dto.engineInfo() );
        vehicleSuggestion.setFuelType( dto.fuelType() );
        vehicleSuggestion.setModelName( dto.modelName() );
        vehicleSuggestion.setYear( dto.year() );

        return vehicleSuggestion;
    }

    @Override
    public VehicleSuggestionResponseDto toSuggestionDto(VehicleSuggestion suggestion) {
        if ( suggestion == null ) {
            return null;
        }

        Long id = null;
        String userId = null;
        String brandName = null;
        String modelName = null;
        Integer year = null;
        String engineInfo = null;
        String fuelType = null;
        Map<String, Object> consumptionData = null;
        String status = null;
        String adminNote = null;
        LocalDateTime submittedAt = null;
        LocalDateTime reviewedAt = null;

        id = suggestion.getId();
        userId = suggestion.getUserId();
        brandName = suggestion.getBrandName();
        modelName = suggestion.getModelName();
        year = suggestion.getYear();
        engineInfo = suggestion.getEngineInfo();
        fuelType = suggestion.getFuelType();
        Map<String, Object> map = suggestion.getConsumptionData();
        if ( map != null ) {
            consumptionData = new LinkedHashMap<String, Object>( map );
        }
        status = suggestion.getStatus();
        adminNote = suggestion.getAdminNote();
        submittedAt = suggestion.getSubmittedAt();
        reviewedAt = suggestion.getReviewedAt();

        VehicleSuggestionResponseDto vehicleSuggestionResponseDto = new VehicleSuggestionResponseDto( id, userId, brandName, modelName, year, engineInfo, fuelType, consumptionData, status, adminNote, submittedAt, reviewedAt );

        return vehicleSuggestionResponseDto;
    }

    @Override
    public List<VehicleSuggestionResponseDto> toSuggestionDtoList(List<VehicleSuggestion> suggestions) {
        if ( suggestions == null ) {
            return null;
        }

        List<VehicleSuggestionResponseDto> list = new ArrayList<VehicleSuggestionResponseDto>( suggestions.size() );
        for ( VehicleSuggestion vehicleSuggestion : suggestions ) {
            list.add( toSuggestionDto( vehicleSuggestion ) );
        }

        return list;
    }
}
