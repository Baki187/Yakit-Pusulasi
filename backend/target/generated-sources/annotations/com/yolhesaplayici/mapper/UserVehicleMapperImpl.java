package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.TrimResponseDto;
import com.yolhesaplayici.dto.UserVehicleRequestDto;
import com.yolhesaplayici.dto.UserVehicleResponseDto;
import com.yolhesaplayici.entity.Brand;
import com.yolhesaplayici.entity.CarModel;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.UserVehicle;
import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import javax.annotation.processing.Generated;
import org.springframework.stereotype.Component;

@Generated(
    value = "org.mapstruct.ap.MappingProcessor",
    date = "2026-07-14T14:40:13+0300",
    comments = "version: 1.5.5.Final, compiler: Eclipse JDT (IDE) 3.46.100.v20260624-0231, environment: Java 21.0.11 (Eclipse Adoptium)"
)
@Component
public class UserVehicleMapperImpl implements UserVehicleMapper {

    @Override
    public UserVehicle toEntity(UserVehicleRequestDto dto) {
        if ( dto == null ) {
            return null;
        }

        UserVehicle userVehicle = new UserVehicle();

        userVehicle.setTrim( userVehicleRequestDtoToTrim( dto ) );
        userVehicle.setActiveFuelType( dto.activeFuelType() );
        userVehicle.setCustomFuelPrice( dto.customFuelPrice() );
        userVehicle.setNickname( dto.nickname() );

        return userVehicle;
    }

    @Override
    public UserVehicleResponseDto toResponseDto(UserVehicle entity) {
        if ( entity == null ) {
            return null;
        }

        Long id = null;
        String userId = null;
        TrimResponseDto trim = null;
        String nickname = null;
        String activeFuelType = null;
        BigDecimal customFuelPrice = null;
        Boolean isPrimary = null;
        LocalDateTime createdAt = null;

        id = entity.getId();
        userId = entity.getUserId();
        trim = toTrimResponseDto( entity.getTrim() );
        nickname = entity.getNickname();
        activeFuelType = entity.getActiveFuelType();
        customFuelPrice = entity.getCustomFuelPrice();
        isPrimary = entity.getIsPrimary();
        createdAt = entity.getCreatedAt();

        UserVehicleResponseDto userVehicleResponseDto = new UserVehicleResponseDto( id, userId, trim, nickname, activeFuelType, customFuelPrice, isPrimary, createdAt );

        return userVehicleResponseDto;
    }

    @Override
    public List<UserVehicleResponseDto> toResponseDtoList(List<UserVehicle> entities) {
        if ( entities == null ) {
            return null;
        }

        List<UserVehicleResponseDto> list = new ArrayList<UserVehicleResponseDto>( entities.size() );
        for ( UserVehicle userVehicle : entities ) {
            list.add( toResponseDto( userVehicle ) );
        }

        return list;
    }

    @Override
    public TrimResponseDto toTrimResponseDto(Trim trim) {
        if ( trim == null ) {
            return null;
        }

        String modelName = null;
        String brandName = null;
        Long id = null;
        String trimName = null;
        Integer year = null;
        String engineFuelType = null;
        BigDecimal consumptionCityL100km = null;
        BigDecimal consumptionHighwayL100km = null;

        modelName = trimModelName( trim );
        brandName = trimModelBrandName( trim );
        id = trim.getId();
        trimName = trim.getTrimName();
        year = trim.getYear();
        engineFuelType = trim.getEngineFuelType();
        consumptionCityL100km = trim.getConsumptionCityL100km();
        consumptionHighwayL100km = trim.getConsumptionHighwayL100km();

        TrimResponseDto trimResponseDto = new TrimResponseDto( id, trimName, year, engineFuelType, consumptionCityL100km, consumptionHighwayL100km, modelName, brandName );

        return trimResponseDto;
    }

    protected Trim userVehicleRequestDtoToTrim(UserVehicleRequestDto userVehicleRequestDto) {
        if ( userVehicleRequestDto == null ) {
            return null;
        }

        Trim trim = new Trim();

        trim.setId( userVehicleRequestDto.trimId() );

        return trim;
    }

    private String trimModelName(Trim trim) {
        if ( trim == null ) {
            return null;
        }
        CarModel model = trim.getModel();
        if ( model == null ) {
            return null;
        }
        String name = model.getName();
        if ( name == null ) {
            return null;
        }
        return name;
    }

    private String trimModelBrandName(Trim trim) {
        if ( trim == null ) {
            return null;
        }
        CarModel model = trim.getModel();
        if ( model == null ) {
            return null;
        }
        Brand brand = model.getBrand();
        if ( brand == null ) {
            return null;
        }
        String name = brand.getName();
        if ( name == null ) {
            return null;
        }
        return name;
    }
}
