package com.yolhesaplayici.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Entity
@Table(name = "fuel_prices")
@Getter @Setter @NoArgsConstructor
public class FuelPrice {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Değerler: 'petrol' | 'diesel' | 'lpg' | 'electric' */
    @Column(name = "fuel_type", nullable = false, unique = true, length = 20)
    private String fuelType;

    @Column(name = "price_tl", nullable = false, precision = 8, scale = 3)
    private BigDecimal priceTl;

    @Column(name = "updated_at")
    private LocalDateTime updatedAt = LocalDateTime.now();
}
