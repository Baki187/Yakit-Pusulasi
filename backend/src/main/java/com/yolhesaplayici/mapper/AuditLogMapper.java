package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.AuditLogDto;
import com.yolhesaplayici.entity.AuditLog;
import com.yolhesaplayici.entity.User;
import org.mapstruct.Mapper;
import org.mapstruct.Mapping;

@Mapper(componentModel = "spring")
public interface AuditLogMapper {

    @Mapping(target = "id", source = "entry.id")
    @Mapping(target = "createdAt", source = "entry.createdAt")
    @Mapping(target = "actorName", source = "actor.displayName")
    @Mapping(target = "targetName", source = "targetName")
    AuditLogDto toDto(AuditLog entry, User actor, String targetName);
}
