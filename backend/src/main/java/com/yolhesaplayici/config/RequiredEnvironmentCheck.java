package com.yolhesaplayici.config;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.env.EnvironmentPostProcessor;
import org.springframework.core.env.ConfigurableEnvironment;

import java.util.List;

/**
 * Veritabanı bağlantısı ve JWT için zorunlu ortam değişkenlerini, Spring bağlamı
 * oluşmadan ÖNCE kontrol eder. Eksikse uygulama açıklayıcı bir mesajla durur.
 *
 * Varsayılan değer yoktur: application.properties içinde ${DB_URL} gibi
 * referanslar bu değişkenlerin ortamda tanımlı olmasını bekler.
 *
 * Kayıt: META-INF/spring.factories
 */
public class RequiredEnvironmentCheck implements EnvironmentPostProcessor {

    static final List<String> REQUIRED = List.of("DB_URL", "DB_USERNAME", "DB_PASSWORD", "JWT_SECRET");

    @Override
    public void postProcessEnvironment(ConfigurableEnvironment environment, SpringApplication application) {
        List<String> missing = REQUIRED.stream()
                .filter(name -> !environment.containsProperty(name))
                .toList();
        if (!missing.isEmpty()) {
            throw new IllegalStateException(
                    "Zorunlu ortam değişkenleri tanımlı değil: " + String.join(", ", missing)
                            + ". Yerel çalıştırma adımları için backend/README.md dosyasına bakın.");
        }
    }
}
