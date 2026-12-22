package com.yolhesaplayici.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.time.Clock;

/** Süre hesaplarının saati; testte sabit saat verilir. Dilim, {@code LocalDateTime.now()} ile aynıdır. */
@Configuration
public class ClockConfig {

    @Bean
    public Clock clock() {
        return Clock.systemDefaultZone();
    }
}
