package com.yolhesaplayici.dto;

import com.yolhesaplayici.service.ConsumptionResolver;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.PositiveOrZero;

import java.math.BigDecimal;
import java.time.LocalDate;

public record FuelLogRequestDto(
    @NotNull(message = "Araç boş olamaz")
    Long userVehicleId,

    @NotNull(message = "Tarih boş olamaz")
    LocalDate fueledAt,

    @NotBlank(message = "Yakıt türü boş olamaz")
    String fuelType,

    /** Litre; elektrikte kWh */
    @NotNull(message = "Miktar boş olamaz")
    @Positive(message = "Miktar 0'dan büyük olmalıdır")
    @DecimalMax(value = "200", message = "Miktar en fazla 200 olabilir")
    BigDecimal liters,

    @NotNull(message = "Tutar boş olamaz")
    @PositiveOrZero(message = "Tutar negatif olamaz")
    @DecimalMax(value = "100000", message = "Tutar en fazla 100000 olabilir")
    BigDecimal totalCostTl,

    @NotNull(message = "Kilometre sayacı boş olamaz")
    @Min(value = 0, message = "Kilometre sayacı negatif olamaz")
    @Max(value = 2_000_000, message = "Kilometre sayacı en fazla 2000000 olabilir")
    Integer odometerKm,

    Boolean isFullTank
) {
    /** Miktar ve tutar doğrulamadan önce sütun ölçeğine yuvarlanır; 0'a yuvarlanan miktar böylece reddedilir. */
    public FuelLogRequestDto {
        liters = ConsumptionResolver.round(liters);
        totalCostTl = ConsumptionResolver.round(totalCostTl);
        isFullTank = isFullTank != null && isFullTank;
    }
}
