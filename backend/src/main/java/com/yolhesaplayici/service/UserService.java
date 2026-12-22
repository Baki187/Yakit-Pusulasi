package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AuthResponseDto;
import com.yolhesaplayici.dto.ChangePasswordRequestDto;
import com.yolhesaplayici.dto.DeleteAccountRequestDto;
import com.yolhesaplayici.dto.MeResponseDto;
import com.yolhesaplayici.dto.UpdateProfileRequestDto;
import com.yolhesaplayici.dto.UpdateSettingsRequestDto;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.exception.LastSuperAdminException;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.exception.WrongPasswordException;
import com.yolhesaplayici.mapper.UserMapper;
import com.yolhesaplayici.repository.PermissionRepository;
import com.yolhesaplayici.repository.UserRepository;
import com.yolhesaplayici.security.PermissionCache;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;

/** Kullanıcının kendi hesabı: profil, parola, ayarlar ve hesap silme. */
@Service
@RequiredArgsConstructor
public class UserService {

    private static final String SUPER_ADMIN = "SUPER_ADMIN";

    private final UserRepository userRepository;
    private final PermissionRepository permissionRepository;
    private final AuthService authService;
    private final RefreshTokenService refreshTokenService;
    private final LoginThrottleService loginThrottleService;
    private final AuditService auditService;
    private final PermissionCache permissionCache;
    private final PasswordEncoder passwordEncoder;
    private final UserMapper userMapper;

    @Transactional(readOnly = true)
    public MeResponseDto getMe(Long userId) {
        return toMeDto(findUser(userId));
    }

    @Transactional
    public MeResponseDto updateProfile(Long userId, UpdateProfileRequestDto request) {
        User user = findUser(userId);
        user.setDisplayName(PasswordPolicy.validateDisplayName(request.displayName()));
        user.setUpdatedAt(LocalDateTime.now());
        permissionCache.evict(userId);
        return toMeDto(user);
    }

    /** Tüm oturumlar kapanır; işlemi yapan cihaz yanıttaki yeni token çiftiyle devam eder. */
    @Transactional
    public AuthResponseDto changePassword(Long userId, ChangePasswordRequestDto request) {
        User user = findUser(userId);
        verifyPassword(user, request.currentPassword(), "currentPassword");
        PasswordPolicy.validateNewPassword(request.newPassword());
        if (passwordEncoder.matches(request.newPassword(), user.getPasswordHash())) {
            throw new IllegalArgumentException("Yeni parola mevcut paroladan farklı olmalıdır");
        }

        user.setPasswordHash(passwordEncoder.encode(request.newPassword()));
        user.setUpdatedAt(LocalDateTime.now());
        refreshTokenService.revokeAll(userId);
        loginThrottleService.reset(user.getEmail());
        auditService.record(AuditActions.PASSWORD_CHANGED, userId, userId);
        return authService.issueTokens(user);
    }

    @Transactional
    public MeResponseDto updateSettings(Long userId, UpdateSettingsRequestDto request) {
        if (request.preferredLanguage() == null && request.routeRetention() == null) {
            throw new IllegalArgumentException("En az bir ayar gönderilmelidir");
        }
        User user = findUser(userId);
        if (request.preferredLanguage() != null) {
            user.setPreferredLanguage(request.preferredLanguage());
        }
        if (request.routeRetention() != null) {
            user.setRouteRetention(request.routeRetention());
        }
        user.setUpdatedAt(LocalDateTime.now());
        return toMeDto(user);
    }

    /** Bağlı satırları veritabanı siler veya boşaltır (yabancı anahtar kuralları). */
    @Transactional
    public void deleteAccount(Long userId, DeleteAccountRequestDto request) {
        User user = findUser(userId);
        verifyPassword(user, request.password(), "password");
        if (SUPER_ADMIN.equals(userMapper.highestRole(user.getRoles()))
                && userRepository.countByRoles_Code(SUPER_ADMIN) <= 1) {
            throw new LastSuperAdminException();
        }
        auditService.record(AuditActions.ACCOUNT_DELETED, userId, userId);
        userRepository.delete(user);
        permissionCache.evict(userId);
    }

    /** Yanlış parola, girişle aynı deneme sayacına işlenir. */
    private void verifyPassword(User user, String password, String field) {
        loginThrottleService.assertNotLocked(user.getEmail());
        if (!passwordEncoder.matches(password, user.getPasswordHash())) {
            loginThrottleService.recordFailure(user.getEmail());
            throw new WrongPasswordException(field);
        }
    }

    private User findUser(Long userId) {
        return userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("Kullanıcı bulunamadı"));
    }

    private MeResponseDto toMeDto(User user) {
        return userMapper.toMeDto(user, permissionRepository.findCodesByUserId(user.getId()));
    }
}
