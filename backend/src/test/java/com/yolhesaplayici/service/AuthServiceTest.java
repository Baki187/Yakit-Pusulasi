package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AuthResponseDto;
import com.yolhesaplayici.dto.LoginRequestDto;
import com.yolhesaplayici.dto.RefreshRequestDto;
import com.yolhesaplayici.dto.RegisterRequestDto;
import com.yolhesaplayici.entity.Role;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.exception.AccountBlockedException;
import com.yolhesaplayici.exception.EmailAlreadyExistsException;
import com.yolhesaplayici.exception.InvalidCredentialsException;
import com.yolhesaplayici.exception.TooManyRequestsException;
import com.yolhesaplayici.mapper.UserMapper;
import com.yolhesaplayici.repository.RoleRepository;
import com.yolhesaplayici.repository.UserRepository;
import com.yolhesaplayici.security.JwtService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mapstruct.factory.Mappers;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.time.Clock;
import java.util.Locale;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoMoreInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class AuthServiceTest {

    private static final Long USER_ID = 7L;
    private static final String EMAIL = "ali@example.com";
    private static final String PASSWORD = "ornekParola1";

    @Mock
    private UserRepository userRepository;
    @Mock
    private RoleRepository roleRepository;
    @Mock
    private RefreshTokenService refreshTokenService;
    @Mock
    private AuditService auditService;

    private final PasswordEncoder passwordEncoder = new BCryptPasswordEncoder(4); // hızlı test için düşük maliyet
    private AuthService service;

    @BeforeEach
    void setUp() {
        service = new AuthService(userRepository, roleRepository, refreshTokenService, new LoginThrottleService(),
                auditService, passwordEncoder, new JwtService("x".repeat(32), 15, Clock.systemUTC()),
                Mappers.getMapper(UserMapper.class));
    }

    @Test
    void registerNormalizesEmailAndHashesPassword() {
        when(roleRepository.findByCode("USER")).thenReturn(Optional.of(userRole()));
        when(userRepository.saveAndFlush(any())).thenAnswer(invocation -> {
            User user = invocation.getArgument(0);
            user.setId(USER_ID);
            return user;
        });
        when(refreshTokenService.issue(USER_ID)).thenReturn("yenileme");

        // Türkçe yerel ayarda "I" harfi "ı" olmamalı
        Locale previous = Locale.getDefault();
        AuthResponseDto response;
        try {
            Locale.setDefault(Locale.forLanguageTag("tr-TR"));
            response = service.register(new RegisterRequestDto(" ALI@Example.COM ", PASSWORD, "  Ali  "));
        } finally {
            Locale.setDefault(previous);
        }

        ArgumentCaptor<User> captor = ArgumentCaptor.forClass(User.class);
        verify(userRepository).saveAndFlush(captor.capture());
        User saved = captor.getValue();
        assertEquals(EMAIL, saved.getEmail());
        assertEquals("Ali", saved.getDisplayName());
        assertNotEquals(PASSWORD, saved.getPasswordHash());
        assertTrue(passwordEncoder.matches(PASSWORD, saved.getPasswordHash()));
        assertEquals("USER", response.user().role());
        assertEquals("yenileme", response.refreshToken());
        assertNotNull(response.accessToken());
        verify(auditService).record("REGISTER", USER_ID, USER_ID);
    }

    @Test
    void registerRejectsExistingEmail() {
        when(userRepository.existsByEmailIgnoreCase(EMAIL)).thenReturn(true);

        assertThrows(EmailAlreadyExistsException.class,
                () -> service.register(new RegisterRequestDto(EMAIL, PASSWORD, "Ali")));
        verify(userRepository, never()).saveAndFlush(any());
    }

    @Test
    void registerTranslatesConcurrentDuplicate() {
        when(roleRepository.findByCode("USER")).thenReturn(Optional.of(userRole()));
        when(userRepository.saveAndFlush(any())).thenThrow(new DataIntegrityViolationException("tekil indeks"));

        assertThrows(EmailAlreadyExistsException.class,
                () -> service.register(new RegisterRequestDto(EMAIL, PASSWORD, "Ali")));
    }

    @Test
    void registerRejectsPasswordOver72Bytes() {
        String password = "ş".repeat(36) + "1"; // 37 karakter, 73 bayt

        assertThrows(IllegalArgumentException.class,
                () -> service.register(new RegisterRequestDto(EMAIL, password, "Ali")));
        verify(userRepository, never()).saveAndFlush(any());
    }

    @Test
    void registerRejectsBlankPaddedDisplayName() {
        assertThrows(IllegalArgumentException.class,
                () -> service.register(new RegisterRequestDto(EMAIL, PASSWORD, "  a  ")));
    }

    @Test
    void loginGivesSameErrorForWrongPasswordAndUnknownEmail() {
        when(userRepository.findByEmailIgnoreCase(EMAIL)).thenReturn(Optional.of(user("active")));
        when(userRepository.findByEmailIgnoreCase("yok@example.com")).thenReturn(Optional.empty());

        InvalidCredentialsException wrongPassword = assertThrows(InvalidCredentialsException.class,
                () -> service.login(new LoginRequestDto(EMAIL, "yanlisParola1")));
        InvalidCredentialsException unknownEmail = assertThrows(InvalidCredentialsException.class,
                () -> service.login(new LoginRequestDto("yok@example.com", PASSWORD)));

        assertEquals(wrongPassword.getMessage(), unknownEmail.getMessage());
        verify(auditService).record("LOGIN_FAILED", USER_ID, USER_ID);
        verifyNoMoreInteractions(auditService); // kayıtlı olmayan e-posta kayıt üretmez
    }

    @Test
    void loginLocksAfterFiveFailuresEvenWithCorrectPassword() {
        when(userRepository.findByEmailIgnoreCase(EMAIL)).thenReturn(Optional.of(user("active")));
        for (int i = 0; i < 5; i++) {
            assertThrows(InvalidCredentialsException.class,
                    () -> service.login(new LoginRequestDto(" ALI@example.com ", "yanlisParola1")));
        }

        assertThrows(TooManyRequestsException.class,
                () -> service.login(new LoginRequestDto(EMAIL, PASSWORD)));
    }

    @Test
    void loginRejectsBlockedUserWithCorrectPassword() {
        when(userRepository.findByEmailIgnoreCase(EMAIL)).thenReturn(Optional.of(user("blocked")));

        assertThrows(AccountBlockedException.class,
                () -> service.login(new LoginRequestDto(EMAIL, PASSWORD)));
        verify(refreshTokenService, never()).issue(any());
    }

    @Test
    void loginUpdatesLastLoginAt() {
        User user = user("active");
        when(userRepository.findByEmailIgnoreCase(EMAIL)).thenReturn(Optional.of(user));
        when(refreshTokenService.issue(USER_ID)).thenReturn("yenileme");
        assertNull(user.getLastLoginAt());

        AuthResponseDto response = service.login(new LoginRequestDto(EMAIL, PASSWORD));

        assertNotNull(user.getLastLoginAt());
        assertEquals("yenileme", response.refreshToken());
        verify(auditService).record("LOGIN", USER_ID, USER_ID);
    }

    @Test
    void refreshOfBlockedUserRevokesAllTokens() {
        when(refreshTokenService.rotate("eski")).thenReturn(new RefreshTokenService.RotatedToken(USER_ID, "yeni"));
        when(userRepository.findById(USER_ID)).thenReturn(Optional.of(user("blocked")));

        assertThrows(AccountBlockedException.class, () -> service.refresh(new RefreshRequestDto("eski")));
        verify(refreshTokenService).revokeAll(USER_ID);
    }

    private User user(String status) {
        User user = new User();
        user.setId(USER_ID);
        user.setEmail(EMAIL);
        user.setDisplayName("Ali");
        user.setPasswordHash(passwordEncoder.encode(PASSWORD));
        user.setStatus(status);
        user.getRoles().add(userRole());
        return user;
    }

    private static Role userRole() {
        Role role = new Role();
        role.setCode("USER");
        return role;
    }
}
