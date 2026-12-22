package com.yolhesaplayici.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Entity
@Table(name = "trims")
@Getter @Setter @NoArgsConstructor
public class Trim {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "model_id", nullable = false)
    private CarModel model;

    @Column(name = "trim_name", length = 200)
    private String trimName;

    @Column
    private Integer year;

    // Motor Bilgisi
    @Column(name = "engine_displacement_cc")
    private Integer engineDisplacementCc;

    @Column(name = "engine_power_hp")
    private Integer enginePowerHp;

    /**
     * Fabrika çıkışı motor tipi — DEĞİŞMEZ
     * Değerler: 'diesel' | 'petrol' | 'electric' | 'phev' | 'hev'
     */
    @Column(name = "engine_fuel_type", nullable = false, length = 20)
    private String engineFuelType;

    // Tüketim verileri
    @Column(name = "consumption_city_l_100km", precision = 5, scale = 2)
    private BigDecimal consumptionCityL100km;

    @Column(name = "consumption_highway_l_100km", precision = 5, scale = 2)
    private BigDecimal consumptionHighwayL100km;

    /**
     * Yalnızca PHEV: elektrik modunda tüketim (kWh/100km).
     * PHEV'lerde consumptionCity/Highway benzin tüketimini (L/100km) tutar.
     */
    @Column(name = "consumption_electric_kwh_100km", precision = 5, scale = 2)
    private BigDecimal consumptionElectricKwh100km;

    // BEV ve PHEV için elektrik menzili
    @Column(name = "electric_range_km")
    private Integer electricRangeKm;

    @Column(name = "co2_g_km")
    private Integer co2GKm;

    /** Değerler: 'eea' | 'carquery' | 'manual' | 'user' */
    @Column(name = "data_source", length = 20)
    private String dataSource = "manual";

    @Column
    private Boolean verified = false;

    @Column(name = "created_at")
    private LocalDateTime createdAt = LocalDateTime.now();

    /** Marka, model ve yıl (mobildeki araç adıyla aynı biçim) */
    public String catalogName() {
        String name = model.getBrand().getName() + " " + model.getName();
        return year == null ? name : name + " (" + year + ")";
    }
}
