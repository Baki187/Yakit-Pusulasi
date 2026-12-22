package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.AdminSettingDto;
import com.yolhesaplayici.entity.AppSetting;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.service.AppSettingKey;
import org.mapstruct.Mapper;
import org.mapstruct.Mapping;

@Mapper(componentModel = "spring")
public interface AppSettingMapper {

    /** @param setting tabloda satır yoksa null */
    @Mapping(target = "key", source = "definition.key")
    @Mapping(target = "defaultValue", source = "definition.defaultValue")
    @Mapping(target = "min", source = "definition.min")
    @Mapping(target = "max", source = "definition.max")
    @Mapping(target = "value", source = "value")
    @Mapping(target = "updatedAt", source = "setting.updatedAt")
    @Mapping(target = "updatedByName", source = "updater.displayName")
    AdminSettingDto toDto(AppSettingKey definition, int value, AppSetting setting, User updater);
}
