package com.yolhesaplayici.config;

import com.yolhesaplayici.entity.Role;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.repository.RoleRepository;
import com.yolhesaplayici.repository.UserRepository;
import com.yolhesaplayici.service.PasswordPolicy;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * SUPER_ADMIN yoksa ilk sistem sahibini ortam değişkenlerinden oluşturur.
 * Değişkenlerin değeri loga ve hata mesajına yazılmaz, yalnızca adı yazılır.
 */
@Slf4j
@Component
public class BootstrapAdminInitializer implements ApplicationRunner {

    private static final String SUPER_ADMIN = "SUPER_ADMIN";
    private static final String DISPLAY_NAME = "Sistem Yöneticisi";
    private static final String EMAIL_VARIABLE = "BOOTSTRAP_ADMIN_EMAIL";
    private static final String PASSWORD_VARIABLE = "BOOTSTRAP_ADMIN_PASSWORD";
    private static final int MAX_EMAIL_LENGTH = 254;

    private final UserRepository userRepository;
    private final RoleRepository roleRepository;
    private final PasswordEncoder passwordEncoder;
    private final String email;
    private final String password;

    public BootstrapAdminInitializer(UserRepository userRepository,
                                     RoleRepository roleRepository,
                                     PasswordEncoder passwordEncoder,
                                     @Value("${bootstrap.admin.email}") String email,
                                     @Value("${bootstrap.admin.password}") String password) {
        this.userRepository = userRepository;
        this.roleRepository = roleRepository;
        this.passwordEncoder = passwordEncoder;
        this.email = PasswordPolicy.normalizeEmail(email);
        this.password = password;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        if (userRepository.countByRoles_Code(SUPER_ADMIN) > 0) {
            log.info("İlk yönetici adımı atlandı: SUPER_ADMIN zaten var");
            return;
        }
        if (email.isBlank() && password.isBlank()) {
            log.warn("SUPER_ADMIN hesabı yok; {} ve {} tanımlanırsa ilk açılışta oluşturulur",
                    EMAIL_VARIABLE, PASSWORD_VARIABLE);
            return;
        }
        validate();
        if (userRepository.existsByEmailIgnoreCase(email)) {
            log.warn("İlk yönetici oluşturulmadı: {} adresi başka bir hesapta kayıtlı", EMAIL_VARIABLE);
            return;
        }

        Role role = roleRepository.findByCode(SUPER_ADMIN)
                .orElseThrow(() -> new IllegalStateException("Rol tanımlı değil: " + SUPER_ADMIN));
        User user = new User();
        user.setEmail(email);
        user.setPasswordHash(passwordEncoder.encode(password));
        user.setDisplayName(DISPLAY_NAME);
        user.getRoles().add(role);
        user = userRepository.save(user);
        log.info("İlk SUPER_ADMIN hesabı oluşturuldu (id={})", user.getId());
    }

    private void validate() {
        if (email.isBlank()) {
            throw new IllegalStateException(EMAIL_VARIABLE + " tanımlı değil; iki değişken birlikte tanımlanmalıdır");
        }
        if (password.isBlank()) {
            throw new IllegalStateException(PASSWORD_VARIABLE + " tanımlı değil; iki değişken birlikte tanımlanmalıdır");
        }
        if (!email.contains("@") || email.length() > MAX_EMAIL_LENGTH) {
            throw new IllegalStateException(EMAIL_VARIABLE + " geçerli bir e-posta adresi olmalıdır");
        }
        try {
            PasswordPolicy.validateNewPassword(password);
        } catch (IllegalArgumentException ex) {
            throw new IllegalStateException(PASSWORD_VARIABLE + " kurala uymuyor: " + ex.getMessage());
        }
    }
}
