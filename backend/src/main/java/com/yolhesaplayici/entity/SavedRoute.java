package com.yolhesaplayici.entity;

import jakarta.persistence.CascadeType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToMany;
import jakarta.persistence.OrderBy;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import org.hibernate.annotations.BatchSize;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "saved_routes")
@Getter @Setter @NoArgsConstructor
public class SavedRoute {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Rotanın sahibi (users.id). */
    @Column(name = "user_id", nullable = false)
    private Long userId;

    /** Araç silinirse veritabanı bu alanı boşaltır. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "user_vehicle_id")
    private UserVehicle userVehicle;

    @Column(nullable = false, length = 100)
    private String name;

    @Column(name = "origin_label", nullable = false, length = 200)
    private String originLabel;

    @Column(name = "origin_lat", nullable = false, precision = 9, scale = 6)
    private BigDecimal originLat;

    @Column(name = "origin_lng", nullable = false, precision = 9, scale = 6)
    private BigDecimal originLng;

    @Column(name = "destination_label", nullable = false, length = 200)
    private String destinationLabel;

    @Column(name = "destination_lat", nullable = false, precision = 9, scale = 6)
    private BigDecimal destinationLat;

    @Column(name = "destination_lng", nullable = false, precision = 9, scale = 6)
    private BigDecimal destinationLng;

    @Column(name = "round_trip", nullable = false)
    private boolean roundTrip;

    /** Haftada kaç gün kullanıldığı; null ise aylık maliyet hesaplanmaz. */
    @Column(name = "days_per_week")
    private Short daysPerWeek;

    @Column(name = "passenger_count", nullable = false)
    private short passengerCount = 1;

    @OneToMany(mappedBy = "savedRoute", cascade = CascadeType.ALL, orphanRemoval = true)
    @OrderBy("position")
    @BatchSize(size = 50) // listede duraklar rota rota değil, topluca okunur
    private List<SavedRouteStop> stops = new ArrayList<>();

    @Column(name = "created_at")
    private LocalDateTime createdAt;

    @Column(name = "updated_at")
    private LocalDateTime updatedAt;

    /** Saklama süresi bu tarihten işler. */
    @Column(name = "last_used_at", nullable = false)
    private LocalDateTime lastUsedAt;
}
