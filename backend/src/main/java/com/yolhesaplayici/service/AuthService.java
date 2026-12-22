package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AuthResponseDto;
import com.yolhesaplayici.dto.LoginRequestDto;
import com.yolhesaplayici.dto.LogoutRequestDto;
import com.yolhesaplayici.dto.RefreshRequestDto;
import com.yolhesaplayici.dto.RegisterRequestDto;
import com.yolhesaplayici.entity.Role;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.exception.AccountBlockedException;
import com.yolhesaplayici.exception.EmailAlreadyExistsException;
import com.yolhesaplayici.exception.InvalidCredentialsException;
import com.yolhesaplayici.exception.RefreshTokenInvalidException;
import com.yolhesaplayici.mapper.UserMapper;
import com.yolhesaplayici.repository.RoleRepository;
import com.yolhesaplayici.repository.UserRepository;
import com.yolhesaplayici.security.JwtService;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;

/** Kayıt, giriş, oturum yenileme ve çıkış. */
@Service
@RequiredArgsConstructor
public class AuthService {

    private static final String DEFAULT_ROLE = "USER";
    /**
     * Hiçbir hesaba ait olmayan özet (maliyet 10). E-posta kayıtlı değilken de karşılaştırma yapılır;
     * yanıt süresi e-postanın kayıtlı olup olmadığını belli etmez.
     */
    private static final String DUMMY_PASSWORD_HASH =
            "$2a$10$yolHesaplayiciSahteOzuzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz.";

    private final UserRepository userRepository;
    private final RoleRepository roleRepository;
    private final RefreshTokenService refreshTokenService;
    private final LoginThrottleService loginThrottleService;
    private final AuditService auditService;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final UserMapper userMapper;

    @Transactional
    public AuthResponseDto register(RegisterRequestDto request) {
        String email = PasswordPolicy.normalizeEmail(request.email());
        String displayName = PasswordPolicy.validateDisplayName(request.displayName());
        PasswordPolicy.validateNewPassword(request.password());
        if (userRepository.existsByEmailIgnoreCase(email)) {
            throw new EmailAlreadyExistsException();
        }
        Role role = roleRepository.findByCode(DEFAULT_ROLE)
                .orElseThrow(() -> new IllegalStateException("Rol tanımlı değil: " + DEFAULT_ROLE));

        User user = new User();
        user.setEmail(email);
        user.setPasswordHash(passwordEncoder.encode(request.password()));
        user.setDisplayName(displayName);
        user.getRoles().add(role);
        try {
            user = userRepository.saveAndFlush(user);
        } catch (DataIntegrityViolationException ex) {
            // Aynı e-postayla eşzamanlı kayıt: denetimi ikisi de geçer, tekil indeks ikincisini reddeder
            throw new EmailAlreadyExistsException();
        }

        AuthResponseDto response = issueTokens(user);
        auditService.record(AuditActions.REGISTER, user.getId(), user.getId());
        return response;
    }

    @Transactional(noRollbackFor = {InvalidCredentialsException.class, AccountBlockedException.class})
    public AuthResponseDto login(LoginRequestDto request) {
        String email = PasswordPolicy.normalizeEmail(request.email());
        loginThrottleService.assertNotLocked(email);

        User user = userRepository.findByEmailIgnoreCase(email).orElse(null);
        String passwordHash = user != null ? user.getPasswordHash() : DUMMY_PASSWORD_HASH;
        boolean passwordMatches = passwordEncoder.matches(request.password(), passwordHash);
        if (user == null || !passwordMatches) {
            loginThrottleService.recordFailure(email);
            if (user != null) { // kayıtlı olmayan e-posta kayıt üretmez
                auditService.record(AuditActions.LOGIN_FAILED, user.getId(), user.getId());
            }
            throw new InvalidCredentialsException();
        }
        if (user.isBlocked()) {
            throw new AccountBlockedException();
        }

        loginThrottleService.reset(email);
        user.setLastLoginAt(LocalDateTime.now());
        userRepository.save(user);
        AuthResponseDto response = issueTokens(user);
        auditService.record(AuditActions.LOGIN, user.getId(), user.getId());
        return response;
    }

    /** {@code noRollbackFor}: token iptalleri, hata yanıtı dönse de kalıcı olmalıdır. */
    @Transactional(noRollbackFor = {RefreshTokenInvalidException.class, AccountBlockedException.class})
    public AuthResponseDto refresh(RefreshRequestDto request) {
        RefreshTokenService.RotatedToken rotated = refreshTokenService.rotate(request.refreshToken());
        User user = userRepository.findById(rotated.userId())
                .orElseThrow(RefreshTokenInvalidException::new);
        if (user.isBlocked()) {
            refreshTokenService.revokeAll(user.getId());
            throw new AccountBlockedException();
        }
        return toResponse(user, rotated.refreshToken());
    }

    @Transactional
    public void logout(LogoutRequestDto request) {
        refreshTokenService.revoke(request.refreshToken())
                .ifPresent(userId -> auditService.record(AuditActions.LOGOUT, userId, userId));
    }

    /** Kullanıcı için yeni erişim ve yenileme token'ı üretir. */
    @Transactional
    public AuthResponseDto issueTokens(User user) {
        return toResponse(user, refreshTokenService.issue(user.getId()));
    }

    private AuthResponseDto toResponse(User user, String refreshToken) {
        return new AuthResponseDto(jwtService.generateAccessToken(user.getId()), refreshToken,
                userMapper.toSummaryDto(user));
    }
}
