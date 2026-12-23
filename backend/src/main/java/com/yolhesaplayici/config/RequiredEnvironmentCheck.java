package com.yolhesaplayici.config;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.env.EnvironmentPostProcessor;
import org.springframework.core.env.ConfigurableEnvironment;
import org.springframework.core.env.Profiles;
import org.springframework.util.StringUtils;

import java.util.ArrayList;
import java.util.List;

/**
 * Veritabanı bağlantısı ve JWT için zorunlu ortam değişkenlerini, Spring bağlamı
 * oluşmadan ÖNCE kontrol eder. Eksikse uygulama açıklayıcı bir mesajla durur.
 *
 * Varsayılan değer yoktur: application.properties içinde ${DB_URL} gibi
 * referanslar bu değişkenlerin ortamda tanımlı olmasını bekler.
 *
 * {@code prod} profilinde bakım ucunun gizli değeri de zorunludur: yoksa uç sessizce kapalı kalırdı.
 *
 * Kayıt: META-INF/spring.factories
 */
public class RequiredEnvironmentCheck implements EnvironmentPostProcessor {

    static final List<String> REQUIRED = List.of("DB_URL", "DB_USERNAME", "DB_PASSWORD", "JWT_SECRET");
    static final String MAINTENANCE_TOKEN = "MAINTENANCE_TOKEN";
    private static final Profiles PRODUCTION = Profiles.of("prod");

    @Override
    public void postProcessEnvironment(ConfigurableEnvironment environment, SpringApplication application) {
        List<String> missing = new ArrayList<>(REQUIRED.stream()
                .filter(name -> !environment.containsProperty(name))
                .toList());
        // Boş değer de eksik sayılır: uç tanımsızda olduğu gibi kapanır
        if (environment.acceptsProfiles(PRODUCTION)
                && !StringUtils.hasText(environment.getProperty(MAINTENANCE_TOKEN))) {
            missing.add(MAINTENANCE_TOKEN);
        }
        if (!missing.isEmpty()) {
            throw new IllegalStateException(
                    "Zorunlu ortam değişkenleri tanımlı değil: " + String.join(", ", missing)
                            + ". Yerel çalıştırma adımları için backend/README.md dosyasına bakın.");
        }
    }
}
