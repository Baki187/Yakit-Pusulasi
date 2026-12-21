package com.yolhesaplayici.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "permissions")
@Getter @Setter @NoArgsConstructor
public class Permission {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** Yetki kodu, ör. 'FUEL_PRICE_UPDATE' */
    @Column(nullable = false, unique = true, length = 50)
    private String code;

    @Column(length = 200)
    private String description;
}
