package com.yolhesaplayici.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/** Hesaplama istatistiği. Koordinat, adres veya etiket içermez. */
@Entity
@Table(name = "route_calculations")
@Getter @Setter @NoArgsConstructor
public class RouteCalculation {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Misafir hesaplamasında null. */
    @Column(name = "user_id")
    private Long userId;

    @Column(name = "trim_id")
    private Long trimId;

    @Column(name = "distance_km", nullable = false, precision = 8, scale = 2)
    private BigDecimal distanceKm;

    @Column(name = "fuel_cost_tl", nullable = false, precision = 9, scale = 2)
    private BigDecimal fuelCostTl;

    @Column(name = "toll_cost_tl", nullable = false, precision = 9, scale = 2)
    private BigDecimal tollCostTl;

    @Column(name = "total_cost_tl", nullable = false, precision = 9, scale = 2)
    private BigDecimal totalCostTl;

    @Column(name = "round_trip", nullable = false)
    private boolean roundTrip;

    @Column(name = "stop_count", nullable = false)
    private short stopCount;

    @Column(name = "created_at")
    private LocalDateTime createdAt = LocalDateTime.now();
}
