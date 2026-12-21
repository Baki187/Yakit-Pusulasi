package com.yolhesaplayici.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import java.time.LocalDateTime;
import java.util.Map;

@Entity
@Table(name = "vehicle_suggestions")
@Getter @Setter @NoArgsConstructor
public class VehicleSuggestion {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Öneriyi gönderen (users.id); hesap silinince NULL olur. */
    @Column(name = "user_id")
    private Long userId;

    @Column(name = "brand_name", length = 100)
    private String brandName;

    @Column(name = "model_name", length = 150)
    private String modelName;

    @Column
    private Integer year;

    @Column(name = "engine_info", columnDefinition = "TEXT")
    private String engineInfo;

    @Column(name = "fuel_type", length = 20)
    private String fuelType;

    /** Tüketim verileri JSONB olarak saklanır */
    @JdbcTypeCode(SqlTypes.JSON)
    @Column(name = "consumption_data", columnDefinition = "jsonb")
    private Map<String, Object> consumptionData;

    /** 'pending' | 'approved' | 'rejected' */
    @Column(length = 20)
    private String status = "pending";

    @Column(name = "admin_note", columnDefinition = "TEXT")
    private String adminNote;

    @Column(name = "submitted_at")
    private LocalDateTime submittedAt = LocalDateTime.now();

    @Column(name = "reviewed_at")
    private LocalDateTime reviewedAt;
}
