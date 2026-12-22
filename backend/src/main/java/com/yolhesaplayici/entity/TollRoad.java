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

/** Ücretli otoyol hattı; ücret kullanılan mesafeyle orantılanır */
@Entity
@Table(name = "toll_roads")
@Getter @Setter @NoArgsConstructor
public class TollRoad {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true, length = 100)
    private String name;

    /** Virgülle ayrılmış yol kodları, ör. {@code O-21,O-51} */
    @Column(name = "road_ref", length = 30)
    private String roadRef;

    /** Yalnızca yol kodu yoksa kullanılır */
    @Column(name = "name_pattern", length = 100)
    private String namePattern;

    /** Köprü hariç */
    @Column(name = "full_price_tl", nullable = false, precision = 8, scale = 2)
    private BigDecimal fullPriceTl;

    @Column(name = "length_km", nullable = false, precision = 6, scale = 1)
    private BigDecimal lengthKm;

    /** Sınırlar; null = sınırsız */
    @Column(name = "min_lat", precision = 9, scale = 6)
    private BigDecimal minLat;

    @Column(name = "max_lat", precision = 9, scale = 6)
    private BigDecimal maxLat;

    @Column(name = "min_lng", precision = 9, scale = 6)
    private BigDecimal minLng;

    @Column(name = "max_lng", precision = 9, scale = 6)
    private BigDecimal maxLng;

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
