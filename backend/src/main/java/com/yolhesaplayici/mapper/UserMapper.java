package com.yolhesaplayici.mapper;

import com.yolhesaplayici.dto.UserSummaryDto;
import com.yolhesaplayici.entity.Role;
import com.yolhesaplayici.entity.User;
import org.mapstruct.Mapper;
import org.mapstruct.Mapping;

import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

@Mapper(componentModel = "spring")
public interface UserMapper {

    /** Yüksekten düşüğe rol önceliği */
    List<String> ROLE_PRIORITY = List.of("SUPER_ADMIN", "ADMIN", "USER");

    @Mapping(target = "role", expression = "java(highestRole(user.getRoles()))")
    UserSummaryDto toSummaryDto(User user);

    /** Kullanıcının rolleri arasından en yüksek olanın kodu; rolü yoksa null */
    default String highestRole(Set<Role> roles) {
        Set<String> codes = roles.stream().map(Role::getCode).collect(Collectors.toSet());
        return ROLE_PRIORITY.stream().filter(codes::contains).findFirst().orElse(null);
    }
}
