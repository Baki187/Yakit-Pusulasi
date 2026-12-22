package com.yolhesaplayici.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

/** Sabit ücretli geçiş (köprü veya tünel) */
@Entity
@Table(name = "toll_points")
@Getter @Setter @NoArgsConstructor
public class TollPoint {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true, length = 100)
    private String name;

    /** 'bridge' | 'tunnel' */
    @Column(nullable = false, length = 20)
    private String type;

    @Column(nullable = false, precision = 9, scale = 6)
    private BigDecimal latitude;

    @Column(nullable = false, precision = 9, scale = 6)
    private BigDecimal longitude;

    @Column(name = "detection_radius_m", nullable = false)
    private Integer detectionRadiusM;

    @Column(name = "price_tl", nullable = false, precision = 8, scale = 2)
    private BigDecimal priceTl;

    @Column(name = "tariff_date", nullable = false)
    private LocalDate tariffDate;

    @Column(nullable = false)
    private boolean active = true;

    @Column(name = "updated_at")
    private LocalDateTime updatedAt;

    /** Son güncelleyen yönetici (users.id); başlangıç verisinde veya hesap silinince NULL */
    @Column(name = "updated_by")
    private Long updatedBy;
}
