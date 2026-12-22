package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AdminUserDetailDto;
import com.yolhesaplayici.dto.AdminUserSummaryDto;
import com.yolhesaplayici.dto.AssignRoleRequestDto;
import com.yolhesaplayici.dto.AuditDetails;
import com.yolhesaplayici.dto.PageResponseDto;
import com.yolhesaplayici.entity.Role;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.exception.LastSuperAdminException;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.mapper.UserMapper;
import com.yolhesaplayici.repository.RoleRepository;
import com.yolhesaplayici.repository.UserRepository;
import com.yolhesaplayici.repository.UserVehicleRepository;
import com.yolhesaplayici.security.AuthenticatedUser;
import com.yolhesaplayici.security.PermissionCache;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.Set;

/**
 * Kullanıcı yönetimi: listeleme, engelleme ve rol atama.
 * Uç yetkisini controller denetler; buradaki rol karşılaştırmaları hedef hesap kurallarıdır.
 */
@Service
@RequiredArgsConstructor
public class AdminUserService {

    private static final String SUPER_ADMIN = "SUPER_ADMIN";
    private static final String USER = "USER";
    private static final String ACTIVE = "active";
    private static final String BLOCKED = "blocked";
    private static final Set<String> STATUS_FILTERS = Set.of("", ACTIVE, BLOCKED);
    private static final int MAX_PAGE_SIZE = 100;
    private static final Sort NEWEST_FIRST = Sort.by(Sort.Direction.DESC, "createdAt", "id");

    private final UserRepository userRepository;
    private final RoleRepository roleRepository;
    private final UserVehicleRepository userVehicleRepository;
    private final RefreshTokenService refreshTokenService;
    private final PermissionCache permissionCache;
    private final AuditService auditService;
    private final UserMapper userMapper;

    @Transactional(readOnly = true)
    public PageResponseDto<AdminUserSummaryDto> list(String q, String status, int page, int size) {
        String statusFilter = status == null ? "" : status.trim();
        if (!STATUS_FILTERS.contains(statusFilter)) {
            throw new IllegalArgumentException("Durum 'active' veya 'blocked' olmalıdır");
        }
        if (page < 0) {
            throw new IllegalArgumentException("Sayfa numarası negatif olamaz");
        }
        if (size < 1 || size > MAX_PAGE_SIZE) {
            throw new IllegalArgumentException("Sayfa boyutu 1-" + MAX_PAGE_SIZE + " arasında olmalıdır");
        }
        String query = q == null ? "" : escapeLike(q.trim());
        return PageResponseDto.of(userRepository.search(query, statusFilter, PageRequest.of(page, size, NEWEST_FIRST))
                .map(userMapper::toAdminSummaryDto));
    }

    @Transactional(readOnly = true)
    public AdminUserDetailDto get(Long id) {
        return toDetailDto(findUser(id));
    }

    @Transactional
    public AdminUserDetailDto block(AuthenticatedUser actor, Long id) {
        return changeStatus(actor, id, BLOCKED, AuditActions.USER_BLOCKED);
    }

    @Transactional
    public AdminUserDetailDto unblock(AuthenticatedUser actor, Long id) {
        return changeStatus(actor, id, ACTIVE, AuditActions.USER_UNBLOCKED);
    }

    @Transactional
    public AdminUserDetailDto assignRole(AuthenticatedUser actor, Long id, AssignRoleRequestDto request) {
        User target = findUser(id);
        String currentRole = assertManageable(actor, target);
        if (request.role().equals(currentRole)) {
            return toDetailDto(target);
        }

        Role role = roleRepository.findByCode(request.role())
                .orElseThrow(() -> new IllegalStateException("Rol tanımlı değil: " + request.role()));
        target.setUpdatedAt(LocalDateTime.now());
        userRepository.deleteRolesOf(id);
        userRepository.insertRole(id, role.getId(), actor.id());
        permissionCache.evict(id);
        auditService.record(AuditActions.ROLE_ASSIGNED, actor.id(), AuditTarget.user(id),
                AuditDetails.changed(currentRole, request.role()));
        return toDetailDto(findUser(id));
    }

    private AdminUserDetailDto changeStatus(AuthenticatedUser actor, Long id, String status, String auditAction) {
        User target = findUser(id);
        assertManageable(actor, target);
        if (status.equals(target.getStatus())) {
            return toDetailDto(target);
        }

        target.setStatus(status);
        target.setUpdatedAt(LocalDateTime.now());
        if (BLOCKED.equals(status)) {
            refreshTokenService.revokeAll(id);
        }
        permissionCache.evict(id);
        auditService.record(auditAction, actor.id(), id);
        return toDetailDto(target);
    }

    /**
     * Hedef hesap kuralları; sıra önemlidir. ADMIN, son SUPER_ADMIN'e karşı da 403 alır; 409 yanıtını
     * yalnızca SUPER_ADMIN görür. Hedefin rolünü döndürür.
     */
    private String assertManageable(AuthenticatedUser actor, User target) {
        String targetRole = userMapper.highestRole(target.getRoles());
        if (!SUPER_ADMIN.equals(actor.role()) && !USER.equals(targetRole)) {
            throw new AccessDeniedException("Yalnızca USER rolündeki hesaplar yönetilebilir");
        }
        if (SUPER_ADMIN.equals(targetRole) && userRepository.countByRoles_Code(SUPER_ADMIN) <= 1) {
            throw new LastSuperAdminException();
        }
        if (target.getId().equals(actor.id())) {
            throw new AccessDeniedException("Kendi hesabınız üzerinde bu işlem yapılamaz");
        }
        if (SUPER_ADMIN.equals(targetRole)) {
            throw new AccessDeniedException("Sistem sahibi hesabı yönetilemez");
        }
        return targetRole;
    }

    private User findUser(Long id) {
        return userRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Kullanıcı bulunamadı: " + id));
    }

    private AdminUserDetailDto toDetailDto(User user) {
        return userMapper.toAdminDetailDto(user, userVehicleRepository.countByUserId(user.getId()));
    }

    /** Aranan metindeki % ve _ joker sayılmaz. */
    private static String escapeLike(String text) {
        return text.replace("!", "!!").replace("%", "!%").replace("_", "!_");
    }
}
