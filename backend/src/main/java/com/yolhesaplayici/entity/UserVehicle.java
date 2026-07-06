package com.yolhesaplayici.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Entity
@Table(name = "user_vehicles")
@Getter @Setter @NoArgsConstructor
public class UserVehicle {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /**
     * Anonim UUID — flutter_secure_storage'dan gelen cihaz kimliği.
     * VARCHAR(100) → ileride Firebase Auth UID ile sorunsuz geçiş mümkün.
     */
    @Column(name = "user_id", nullable = false, length = 100)
    private String userId;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "trim_id", nullable = false)
    private Trim trim;

    @Column(length = 100)
    private String nickname;

    /**
     * Kullanıcının O AN kullandığı yakıt türü.
     * engine_fuel_type'dan farklı olabilir (LPG dönüşümü vb.).
     * Değerler: 'diesel' | 'petrol' | 'lpg' | 'electric'
     */
    @Column(name = "active_fuel_type", nullable = false, length = 20)
    private String activeFuelType;

    /**
     * Kullanıcının girdiği özel yakıt fiyatı.
     * NULL ise API'dan gelen güncel fiyat kullanılır.
     */
    @Column(name = "custom_fuel_price", precision = 8, scale = 2)
    private BigDecimal customFuelPrice;

    /** Ana ekranda gösterilecek araç. Bir userId için yalnızca bir true. */
    @Column(name = "is_primary")
    private Boolean isPrimary = false;

    @Column(name = "created_at")
    private LocalDateTime createdAt = LocalDateTime.now();
}
