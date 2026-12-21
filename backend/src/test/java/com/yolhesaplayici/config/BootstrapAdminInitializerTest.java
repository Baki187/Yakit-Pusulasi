package com.yolhesaplayici.config;

import com.yolhesaplayici.entity.Role;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.repository.RoleRepository;
import com.yolhesaplayici.repository.UserRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith({MockitoExtension.class, OutputCaptureExtension.class})
class BootstrapAdminInitializerTest {

    private static final String EMAIL = "kurucu@example.com";
    private static final String PASSWORD = "ornekParola1";

    @Mock
    private UserRepository userRepository;
    @Mock
    private RoleRepository roleRepository;

    private final PasswordEncoder passwordEncoder = new BCryptPasswordEncoder(4); // hızlı test için düşük maliyet

    @Test
    void skipsWhenSuperAdminExists(CapturedOutput output) {
        when(userRepository.countByRoles_Code("SUPER_ADMIN")).thenReturn(1L);

        run(EMAIL, "zayif"); // SUPER_ADMIN varken değişkenler denetlenmez

        verify(userRepository, never()).save(any());
        assertTrue(output.getOut().contains("İlk yönetici adımı atlandı: SUPER_ADMIN zaten var"));
    }

    @Test
    void warnsAndContinuesWhenVariablesAreEmpty(CapturedOutput output) {
        run("", "");

        verify(userRepository, never()).save(any());
        assertTrue(output.getOut().contains("WARN"));
        assertTrue(output.getOut().contains("SUPER_ADMIN hesabı yok"));
    }

    @Test
    void failsWhenOnlyEmailIsDefined() {
        assertFailsNaming("BOOTSTRAP_ADMIN_PASSWORD", EMAIL, "");
    }

    @Test
    void failsWhenOnlyPasswordIsDefined() {
        assertFailsNaming("BOOTSTRAP_ADMIN_EMAIL", "", PASSWORD);
    }

    @Test
    void failsOnInvalidEmail() {
        assertFailsNaming("BOOTSTRAP_ADMIN_EMAIL", "gecersiz-adres", PASSWORD);
    }

    @Test
    void failsOnWeakPassword() {
        assertFailsNaming("BOOTSTRAP_ADMIN_PASSWORD", EMAIL, "rakamsizparola");
    }

    @Test
    void doesNotTouchExistingAccount(CapturedOutput output) {
        when(userRepository.existsByEmailIgnoreCase(EMAIL)).thenReturn(true);

        run(EMAIL, PASSWORD);

        verify(userRepository, never()).save(any());
        assertTrue(output.getOut().contains("İlk yönetici oluşturulmadı"));
        assertFalse(output.getAll().contains(EMAIL));
    }

    @Test
    void createsSingleSuperAdmin(CapturedOutput output) {
        Role role = new Role();
        role.setCode("SUPER_ADMIN");
        when(roleRepository.findByCode("SUPER_ADMIN")).thenReturn(Optional.of(role));
        when(userRepository.save(any())).thenAnswer(invocation -> {
            User user = invocation.getArgument(0);
            user.setId(1L);
            return user;
        });

        run(" Kurucu@Example.COM ", PASSWORD);

        ArgumentCaptor<User> captor = ArgumentCaptor.forClass(User.class);
        verify(userRepository).save(captor.capture());
        User saved = captor.getValue();
        assertEquals(EMAIL, saved.getEmail());
        assertEquals("Sistem Yöneticisi", saved.getDisplayName());
        assertEquals(List.of("SUPER_ADMIN"), saved.getRoles().stream().map(Role::getCode).toList());
        assertNotEquals(PASSWORD, saved.getPasswordHash());
        assertTrue(passwordEncoder.matches(PASSWORD, saved.getPasswordHash()));
        assertTrue(output.getOut().contains("İlk SUPER_ADMIN hesabı oluşturuldu (id=1)"));
        assertFalse(output.getAll().contains(EMAIL));
        assertFalse(output.getAll().contains(PASSWORD));
    }

    private void assertFailsNaming(String variable, String email, String password) {
        IllegalStateException ex = assertThrows(IllegalStateException.class, () -> run(email, password));

        assertTrue(ex.getMessage().contains(variable));
        for (String value : List.of(email, password)) {
            assertFalse(!value.isEmpty() && ex.getMessage().contains(value), "Mesaj değişkenin değerini içeriyor");
        }
        verify(userRepository, never()).save(any());
    }

    private void run(String email, String password) {
        new BootstrapAdminInitializer(userRepository, roleRepository, passwordEncoder, email, password).run(null);
    }
}
