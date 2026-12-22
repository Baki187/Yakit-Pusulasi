package com.yolhesaplayici.entity;

import com.yolhesaplayici.dto.AuditDetails;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import java.time.LocalDateTime;

/** Güvenlik olayı veya yönetici işlemi. Yazıldıktan sonra değişmez. */
@Entity
@Table(name = "audit_logs")
@Getter @Setter @NoArgsConstructor
public class AuditLog {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Otomatik işlemde veya hesap silindiyse null. */
    @Column(name = "actor_user_id")
    private Long actorUserId;

    /** AuditActions sabitlerinden biri */
    @Column(nullable = false, length = 50)
    private String action;

    /** AuditTarget türlerinden biri */
    @Column(name = "target_type", length = 30)
    private String targetType;

    /** Kimlik, yakıt türü veya ayar anahtarı */
    @Column(name = "target_id", length = 50)
    private String targetId;

    @JdbcTypeCode(SqlTypes.JSON)
    @Column(columnDefinition = "jsonb")
    private AuditDetails details;

    @Column(name = "created_at")
    private LocalDateTime createdAt = LocalDateTime.now();
}
