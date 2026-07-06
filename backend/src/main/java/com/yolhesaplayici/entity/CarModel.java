package com.yolhesaplayici.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "models",
       uniqueConstraints = @UniqueConstraint(columnNames = {"brand_id", "name"}))
@Getter @Setter @NoArgsConstructor
public class CarModel {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "brand_id", nullable = false)
    private Brand brand;

    @Column(nullable = false, length = 150)
    private String name;

    @Column(name = "start_year")
    private Integer startYear;

    // NULL = hâlâ üretimde
    @Column(name = "end_year")
    private Integer endYear;
}
