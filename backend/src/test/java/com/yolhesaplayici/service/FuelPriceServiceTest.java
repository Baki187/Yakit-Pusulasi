package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AuditDetails;
import com.yolhesaplayici.dto.FuelPriceUpdateItemDto;
import com.yolhesaplayici.entity.FuelPrice;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.mapper.FuelPriceMapper;
import com.yolhesaplayici.repository.FuelPriceRepository;
import com.yolhesaplayici.repository.UserRepository;
import org.junit.jupiter.api.Test;
import org.mapstruct.factory.Mappers;
import org.mockito.ArgumentCaptor;
import org.springframework.context.ApplicationEventPublisher;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class FuelPriceServiceTest {

    private static final LocalDateTime OLD = LocalDateTime.of(2026, 1, 1, 12, 0);

    private final FuelPriceRepository repository = mock(FuelPriceRepository.class);
    private final AuditService auditService = mock(AuditService.class);
    private final AppSettingsService appSettingsService = mock(AppSettingsService.class);
    private final ApplicationEventPublisher eventPublisher = mock(ApplicationEventPublisher.class);
    private final FuelPriceService service = new FuelPriceService(repository, mock(UserRepository.class),
            Mappers.getMapper(FuelPriceMapper.class), auditService, appSettingsService, eventPublisher);

    @Test
    void priceIsStaleOnlyAfterMaxAge() {
        LocalDateTime now = LocalDateTime.of(2026, 12, 22, 10, 0);

        assertFalse(FuelPriceService.isStale(now, now, 7));
        assertFalse(FuelPriceService.isStale(now.minusDays(7), now, 7));
        assertTrue(FuelPriceService.isStale(now.minusDays(7).minusSeconds(1), now, 7));
    }

    @Test
    void maxAgeComesFromSettings() {
        FuelPrice price = price("petrol", "42");
        price.setUpdatedAt(LocalDateTime.now().minusDays(2));

        when(appSettingsService.get(AppSettingKey.FUEL_PRICE_AGE_DAYS)).thenReturn(7);
        assertFalse(service.isStale(price));
        when(appSettingsService.get(AppSettingKey.FUEL_PRICE_AGE_DAYS)).thenReturn(1);
        assertTrue(service.isStale(price));
    }

    @Test
    void pricesHaveFixedOrderAndUnit() {
        when(repository.findAll()).thenReturn(List.of(
                price("electric", "5.5"), price("lpg", "18.5"), price("diesel", "41"), price("petrol", "42")));

        assertEquals(List.of("petrol L", "diesel L", "lpg L", "electric kWh"), service.getPrices().stream()
                .map(price -> price.fuelType() + " " + price.unit()).toList());
    }

    @Test
    void unknownTypeIsNotFound() {
        assertThrows(ResourceNotFoundException.class, () -> service.getPrice("kerosene"));
    }

    @Test
    void eventIsPublishedOnlyForChangedPrice() {
        FuelPrice petrol = price("petrol", "42.000");
        FuelPrice diesel = price("diesel", "41.000");
        when(repository.findForUpdate(any())).thenReturn(List.of(petrol, diesel));

        service.update(9L, List.of(item("petrol", "55.1"), item("diesel", "41")));

        ArgumentCaptor<Object> event = ArgumentCaptor.forClass(Object.class);
        verify(eventPublisher).publishEvent(event.capture()); // tam bir kez
        assertEquals(new FuelPriceChangedEvent("petrol", new BigDecimal("42.000"), new BigDecimal("55.100"),
                petrol.getUpdatedAt()), event.getValue());
        // Teyit edilen fiyatın da tarihi ve güncelleyeni yenilenir
        for (FuelPrice price : List.of(petrol, diesel)) {
            assertTrue(price.getUpdatedAt().isAfter(OLD));
            assertEquals(9L, price.getUpdatedBy());
        }
        // Her tür için ayrı kayıt; teyitte eski ve yeni değer eşittir
        verify(auditService).record("FUEL_PRICE_UPDATED", 9L, new AuditTarget("fuel_price", "petrol"),
                AuditDetails.changed("42.000", "55.100"));
        verify(auditService).record("FUEL_PRICE_UPDATED", 9L, new AuditTarget("fuel_price", "diesel"),
                AuditDetails.changed("41.000", "41.000"));
    }

    @Test
    void sourceUpdateHasNoUpdater() {
        FuelPrice petrol = price("petrol", "42.000");
        petrol.setUpdatedBy(3L);
        when(repository.findForUpdate(any())).thenReturn(List.of(petrol));

        service.updateFromSource(9L, List.of(item("petrol", "50")));

        assertNull(petrol.getUpdatedBy());
        verify(eventPublisher).publishEvent(any(Object.class));
        verify(auditService).record("FUEL_PRICE_UPDATED", 9L, new AuditTarget("fuel_price", "petrol"),
                AuditDetails.changed("42.000", "50.000"));
    }

    private static FuelPriceUpdateItemDto item(String fuelType, String price) {
        return new FuelPriceUpdateItemDto(fuelType, new BigDecimal(price));
    }

    private static FuelPrice price(String fuelType, String value) {
        FuelPrice price = new FuelPrice();
        price.setFuelType(fuelType);
        price.setPriceTl(new BigDecimal(value));
        price.setUpdatedAt(OLD);
        return price;
    }
}
