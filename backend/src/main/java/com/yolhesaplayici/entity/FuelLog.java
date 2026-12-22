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

/** Yakıt alımı */
@Entity
@Table(name = "fuel_logs")
@Getter @Setter @NoArgsConstructor
public class FuelLog {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Kaydın sahibi (users.id). */
    @Column(name = "user_id", nullable = false)
    private Long userId;

    @Column(name = "user_vehicle_id", nullable = false)
    private Long userVehicleId;

    @Column(name = "fueled_at", nullable = false)
    private LocalDate fueledAt;

    /** 'diesel' | 'petrol' | 'lpg' | 'electric' */
    @Column(name = "fuel_type", nullable = false, length = 20)
    private String fuelType;

    /** Litre; elektrikte kWh */
    @Column(nullable = false, precision = 7, scale = 2)
    private BigDecimal liters;

    @Column(name = "total_cost_tl", nullable = false, precision = 9, scale = 2)
    private BigDecimal totalCostTl;

    @Column(name = "odometer_km", nullable = false)
    private Integer odometerKm;

    @Column(name = "is_full_tank", nullable = false)
    private Boolean isFullTank = false;

    @Column(name = "created_at")
    private LocalDateTime createdAt = LocalDateTime.now();
}
