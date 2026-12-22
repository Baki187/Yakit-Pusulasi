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

    /** Aracın sahibi (users.id). */
    @Column(name = "user_id", nullable = false)
    private Long userId;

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

    /** Fabrika tüketimine yüzde fark. Doğrudan değerlerle birlikte dolu olamaz. */
    @Column(name = "consumption_adjustment_percent", precision = 5, scale = 2)
    private BigDecimal consumptionAdjustmentPercent;

    /** Kullanıcının girdiği şehir içi tüketim (elektrikli araçta kWh/100km). */
    @Column(name = "custom_consumption_city_l_100km", precision = 5, scale = 2)
    private BigDecimal customConsumptionCityL100km;

    /** Kullanıcının girdiği otoyol tüketimi (elektrikli araçta kWh/100km). */
    @Column(name = "custom_consumption_highway_l_100km", precision = 5, scale = 2)
    private BigDecimal customConsumptionHighwayL100km;

    /** Ana ekranda gösterilecek araç. Bir userId için yalnızca bir true. */
    @Column(name = "is_primary", nullable = false)
    private Boolean isPrimary = false;

    @Column(name = "created_at")
    private LocalDateTime createdAt = LocalDateTime.now();

    /** Takma ad; yoksa katalog adı */
    public String displayName() {
        return nickname != null && !nickname.isBlank() ? nickname : trim.catalogName();
    }
}
