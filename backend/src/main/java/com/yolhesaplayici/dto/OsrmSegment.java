package com.yolhesaplayici.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class OsrmSegment {
    private String type; // "URBAN" veya "HIGHWAY"
    private double distanceKm;
}
