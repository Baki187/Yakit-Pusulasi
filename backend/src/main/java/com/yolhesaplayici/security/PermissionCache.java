package com.yolhesaplayici.security;

import com.github.benmanes.caffeine.cache.Cache;
import com.github.benmanes.caffeine.cache.Caffeine;
import com.yolhesaplayici.entity.Permission;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.mapper.UserMapper;
import com.yolhesaplayici.repository.PermissionRepository;
import com.yolhesaplayici.repository.RoleRepository;
import com.yolhesaplayici.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.time.Duration;
import java.util.Optional;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * Kullanıcı durumunu ve yetkilerini 60 saniye bellekte tutar.
 * Rol değişikliği, engelleme ve hesap silmede {@link #evict(Long)} çağrılmalıdır.
 */
@Component
@RequiredArgsConstructor
public class PermissionCache {

    private static final Duration TTL = Duration.ofSeconds(60);
    private static final int MAX_USERS = 10_000;
    private static final String GUEST = "GUEST";

    private final UserRepository userRepository;
    private final RoleRepository roleRepository;
    private final PermissionRepository permissionRepository;
    private final UserMapper userMapper;

    private final Cache<Long, UserAccess> users =
            Caffeine.newBuilder().expireAfterWrite(TTL).maximumSize(MAX_USERS).build();
    private final Cache<String, Set<String>> guest =
            Caffeine.newBuilder().expireAfterWrite(TTL).maximumSize(1).build();

    /** Kullanıcı yoksa boş döner (yokluk önbelleğe alınmaz). */
    public Optional<UserAccess> find(Long userId) {
        return Optional.ofNullable(users.get(userId, this::load));
    }

    /** Hesapsız isteklere uygulanan yetkiler */
    public Set<String> guestPermissions() {
        return guest.get(GUEST, this::loadRolePermissions);
    }

    /**
     * Açık bir işlem varsa kayıt, işlem tamamlanınca silinir: daha erken silinseydi eşzamanlı bir istek
     * henüz değişmemiş satırı okuyup eski yetkileri yeniden önbelleğe alabilirdi.
     */
    public void evict(Long userId) {
        if (!TransactionSynchronizationManager.isSynchronizationActive()) {
            users.invalidate(userId);
            return;
        }
        TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
            @Override
            public void afterCommit() {
                users.invalidate(userId);
            }
        });
    }

    public void evictAll() {
        users.invalidateAll();
        guest.invalidateAll();
    }

    private UserAccess load(Long userId) {
        return userRepository.findById(userId).map(this::toAccess).orElse(null);
    }

    private UserAccess toAccess(User user) {
        return new UserAccess(user.getId(), user.getEmail(), user.getDisplayName(), user.isBlocked(),
                userMapper.highestRole(user.getRoles()),
                Set.copyOf(permissionRepository.findCodesByUserId(user.getId())));
    }

    private Set<String> loadRolePermissions(String roleCode) {
        return roleRepository.findByCode(roleCode)
                .orElseThrow(() -> new IllegalStateException("Rol tanımlı değil: " + roleCode))
                .getPermissions().stream()
                .map(Permission::getCode)
                .collect(Collectors.toUnmodifiableSet());
    }
}
