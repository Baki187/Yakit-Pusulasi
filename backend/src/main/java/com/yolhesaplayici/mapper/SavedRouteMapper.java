package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.GeoPointDto;
import com.yolhesaplayici.dto.RouteCostRequestDto;
import com.yolhesaplayici.dto.SavedRouteRequestDto;
import com.yolhesaplayici.dto.SavedRouteResponseDto;
import com.yolhesaplayici.dto.SavedRouteSummaryDto;
import com.yolhesaplayici.dto.VehicleInputDto;
import com.yolhesaplayici.entity.SavedRoute;
import com.yolhesaplayici.entity.SavedRouteStop;
import com.yolhesaplayici.entity.UserVehicle;
import org.mapstruct.Mapper;
import org.mapstruct.Mapping;
import org.mapstruct.MappingTarget;
import org.mapstruct.Named;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;

/** Koordinat adı API'de {@code lon}, veritabanında {@code lng}'dir. */
@Mapper(componentModel = "spring")
public interface SavedRouteMapper {

    int COORDINATE_SCALE = 6;

    /** Araç ve duraklar servis tarafından yazılır. */
    @Mapping(target = "id", ignore = true)
    @Mapping(target = "userId", ignore = true)
    @Mapping(target = "userVehicle", ignore = true)
    @Mapping(target = "stops", ignore = true)
    @Mapping(target = "createdAt", ignore = true)
    @Mapping(target = "updatedAt", ignore = true)
    @Mapping(target = "lastUsedAt", ignore = true)
    @Mapping(target = "originLabel", source = "origin.label", qualifiedByName = "label")
    @Mapping(target = "originLat", source = "origin.lat", qualifiedByName = "coordinate")
    @Mapping(target = "originLng", source = "origin.lon", qualifiedByName = "coordinate")
    @Mapping(target = "destinationLabel", source = "destination.label", qualifiedByName = "label")
    @Mapping(target = "destinationLat", source = "destination.lat", qualifiedByName = "coordinate")
    @Mapping(target = "destinationLng", source = "destination.lon", qualifiedByName = "coordinate")
    void update(SavedRouteRequestDto dto, @MappingTarget SavedRoute route);

    @Mapping(target = "id", ignore = true)
    @Mapping(target = "savedRoute", source = "route")
    @Mapping(target = "position", source = "position")
    @Mapping(target = "label", source = "point.label", qualifiedByName = "label")
    @Mapping(target = "lat", source = "point.lat", qualifiedByName = "coordinate")
    @Mapping(target = "lng", source = "point.lon", qualifiedByName = "coordinate")
    SavedRouteStop toStop(GeoPointDto point, SavedRoute route, int position);

    @Mapping(target = "origin", source = "route", qualifiedByName = "origin")
    @Mapping(target = "destination", source = "route", qualifiedByName = "destination")
    @Mapping(target = "userVehicleId", source = "route.userVehicle.id")
    @Mapping(target = "vehicle", source = "route.userVehicle")
    SavedRouteResponseDto toResponseDto(SavedRoute route, LocalDateTime expiresAt);

    @Mapping(target = "stopCount", expression = "java(route.getStops().size())")
    @Mapping(target = "vehicleName", source = "route.userVehicle", qualifiedByName = "vehicleName")
    SavedRouteSummaryDto toSummaryDto(SavedRoute route, LocalDateTime expiresAt);

    @Mapping(target = "lon", source = "lng")
    GeoPointDto toPoint(SavedRouteStop stop);

    /** Kayıtlı rotayı hesaplama modülünün isteğine çevirir. */
    default RouteCostRequestDto toCalculationRequest(SavedRoute route, Long userVehicleId) {
        return new RouteCostRequestDto(originOf(route),
                route.getStops().stream().map(this::toPoint).toList(),
                destinationOf(route),
                new VehicleInputDto(userVehicleId, null, null, null),
                route.isRoundTrip(), (int) route.getPassengerCount());
    }

    default SavedRouteResponseDto.VehicleRef toVehicleRef(UserVehicle vehicle) {
        return vehicle == null ? null : new SavedRouteResponseDto.VehicleRef(vehicle.getId(), vehicle.displayName());
    }

    @Named("vehicleName")
    default String vehicleNameOf(UserVehicle vehicle) {
        return vehicle == null ? null : vehicle.displayName();
    }

    @Named("origin")
    default GeoPointDto originOf(SavedRoute route) {
        return toPoint(route.getOriginLabel(), route.getOriginLat(), route.getOriginLng());
    }

    @Named("destination")
    default GeoPointDto destinationOf(SavedRoute route) {
        return toPoint(route.getDestinationLabel(), route.getDestinationLat(), route.getDestinationLng());
    }

    @Named("label")
    default String stripLabel(String label) {
        return label.strip();
    }

    /** Sütun ölçeğine (yaklaşık 10 cm) yuvarlar. */
    @Named("coordinate")
    default BigDecimal toCoordinate(Double degrees) {
        return BigDecimal.valueOf(degrees).setScale(COORDINATE_SCALE, RoundingMode.HALF_UP);
    }

    private static GeoPointDto toPoint(String label, BigDecimal lat, BigDecimal lng) {
        return new GeoPointDto(lat.doubleValue(), lng.doubleValue(), label);
    }
}
