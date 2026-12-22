package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AdminSettingDto;
import com.yolhesaplayici.dto.AuditDetails;
import com.yolhesaplayici.dto.SettingUpdateItemDto;
import com.yolhesaplayici.entity.AppSetting;
import com.yolhesaplayici.exception.InvalidFieldException;
import com.yolhesaplayici.mapper.AppSettingMapper;
import com.yolhesaplayici.repository.AppSettingRepository;
import com.yolhesaplayici.repository.UserRepository;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.EnumSource;
import org.junit.jupiter.params.provider.ValueSource;
import org.mapstruct.factory.Mappers;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.verifyNoMoreInteractions;
import static org.mockito.Mockito.when;

class AppSettingsServiceTest {

    private static final Long ACTOR_ID = 9L;

    private final AppSettingRepository repository = mock(AppSettingRepository.class);
    private final AuditService auditService = mock(AuditService.class);
    private final AppSettingsService service = new AppSettingsService(repository, mock(UserRepository.class),
            auditService, Mappers.getMapper(AppSettingMapper.class),
            Clock.fixed(Instant.parse("2026-12-22T10:00:00Z"), ZoneOffset.UTC));

    @AfterEach
    void clearSynchronization() {
        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            TransactionSynchronizationManager.clearSynchronization();
        }
    }

    @ParameterizedTest
    @EnumSource(AppSettingKey.class)
    void missingSettingFallsBackToDefault(AppSettingKey key) {
        assertEquals(key.getDefaultValue(), service.get(key));
    }

    @ParameterizedTest
    @ValueSource(strings = {"", "abc", "7.5", "0", "21", "-1", "99999999999"})
    void invalidStoredValueFallsBackToDefault(String stored) {
        givenStored(setting("max_vehicles_per_user", stored));

        assertEquals(5, service.get(AppSettingKey.MAX_VEHICLES));
    }

    @Test
    void storedValueIsReadOnce() {
        givenStored(setting("max_vehicles_per_user", "12"));

        assertEquals(12, service.get(AppSettingKey.MAX_VEHICLES));
        assertEquals(12, service.getAppConfig().maxVehiclesPerUser());
        verify(repository, times(1)).findAll();
    }

    @Test
    void changeIsVisibleOnlyAfterCommit() {
        givenStored(setting("max_route_stops", "8"));
        assertEquals(8, service.get(AppSettingKey.MAX_STOPS));

        TransactionSynchronizationManager.initSynchronization();
        service.update(ACTOR_ID, List.of(item("max_route_stops", "3")));
        assertEquals(8, service.get(AppSettingKey.MAX_STOPS));

        TransactionSynchronizationManager.getSynchronizations().forEach(TransactionSynchronization::afterCommit);
        TransactionSynchronizationManager.clearSynchronization();
        assertEquals(3, service.get(AppSettingKey.MAX_STOPS));
        assertDoesNotThrow(() -> service.requireStopLimit(3));
        assertEquals("stops",
                assertThrows(InvalidFieldException.class, () -> service.requireStopLimit(4)).getField());
    }

    @Test
    void updateStoresActorAndAudit() {
        AppSetting stored = setting("max_vehicles_per_user", "5");
        givenStored(stored);

        List<AdminSettingDto> result = service.update(ACTOR_ID, List.of(item("max_vehicles_per_user", "7")));

        assertEquals("7", stored.getSettingValue());
        assertEquals(ACTOR_ID, stored.getUpdatedBy());
        assertEquals(new AdminSettingDto("max_vehicles_per_user", 7, 5, 1, 20,
                LocalDateTime.of(2026, 12, 22, 10, 0), null), result.get(0));
        verify(auditService).record("SETTING_CHANGED", ACTOR_ID,
                new AuditTarget("setting", "max_vehicles_per_user"), AuditDetails.changed("5", "7"));
        verifyNoMoreInteractions(auditService);
    }

    @Test
    void sameValueIsNotAChange() {
        AppSetting stored = setting("max_vehicles_per_user", "5");
        givenStored(stored);

        service.update(ACTOR_ID, List.of(item("max_vehicles_per_user", "5")));

        assertNull(stored.getUpdatedBy());
        verify(repository, never()).save(any());
        verifyNoInteractions(auditService);
    }

    @ParameterizedTest
    @ValueSource(strings = {"0", "21", "5.5", "-3", "1E+30"})
    void invalidValueChangesNothing(String value) {
        AppSetting stops = setting("max_route_stops", "8");
        givenStored(stops);

        InvalidFieldException ex = assertThrows(InvalidFieldException.class, () -> service.update(ACTOR_ID,
                List.of(item("max_route_stops", "3"), item("max_vehicles_per_user", value))));

        assertEquals("max_vehicles_per_user", ex.getField());
        assertEquals("8", stops.getSettingValue());
        verifyNoInteractions(repository, auditService);
    }

    @Test
    void unknownAndRepeatedKeysAreRejected() {
        assertEquals("yok", assertThrows(InvalidFieldException.class,
                () -> service.update(ACTOR_ID, List.of(item("yok", "1")))).getField());
        assertEquals("max_route_stops", assertThrows(InvalidFieldException.class, () -> service.update(ACTOR_ID,
                List.of(item("max_route_stops", "3"), item("max_route_stops", "4")))).getField());
        verifyNoInteractions(repository, auditService);
    }

    @Test
    void listKeepsDefinitionOrder() {
        givenStored(setting("max_route_stops", "4"), setting("max_vehicles_per_user", "6"));

        assertEquals(List.of("max_vehicles_per_user 6", "max_route_stops 4", "fuel_price_max_age_days 7",
                        "calculation_stats_retention_months 12"),
                service.list().stream().map(setting -> setting.key() + " " + setting.value()).toList());
    }

    private void givenStored(AppSetting... settings) {
        when(repository.findAll()).thenAnswer(invocation -> new ArrayList<>(List.of(settings)));
        when(repository.findAllForUpdate()).thenAnswer(invocation -> new ArrayList<>(List.of(settings)));
    }

    private static AppSetting setting(String key, String value) {
        AppSetting setting = new AppSetting();
        setting.setSettingKey(key);
        setting.setSettingValue(value);
        return setting;
    }

    private static SettingUpdateItemDto item(String key, String value) {
        return new SettingUpdateItemDto(key, new BigDecimal(value));
    }
}
