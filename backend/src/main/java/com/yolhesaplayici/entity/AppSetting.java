package com.yolhesaplayici.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDateTime;

/** Yöneticinin değiştirebildiği uygulama ayarı. Anahtarların anlamı ve aralığı AppSettingKey'dedir. */
@Entity
@Table(name = "app_settings")
@Getter @Setter @NoArgsConstructor
public class AppSetting {

    @Id
    @Column(name = "setting_key", length = 60)
    private String settingKey;

    @Column(name = "setting_value", nullable = false, length = 200)
    private String settingValue;

    @Column(length = 200)
    private String description;

    @Column(name = "updated_at")
    private LocalDateTime updatedAt = LocalDateTime.now();

    /** Son değiştiren yönetici (users.id); başlangıç değerinde null. */
    @Column(name = "updated_by")
    private Long updatedBy;
}
