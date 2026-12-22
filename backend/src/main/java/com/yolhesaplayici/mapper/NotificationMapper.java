package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.NotificationPreferenceDto;
import com.yolhesaplayici.dto.NotificationResponseDto;
import com.yolhesaplayici.entity.Notification;
import com.yolhesaplayici.entity.NotificationPreference;
import org.mapstruct.Mapper;

@Mapper(componentModel = "spring")
public interface NotificationMapper {

    NotificationResponseDto toResponseDto(Notification notification);

    NotificationPreferenceDto toPreferenceDto(NotificationPreference preference);
}
