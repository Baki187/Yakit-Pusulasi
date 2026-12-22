package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.UserVehicle;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.exception.VehicleLimitExceededException;
import com.yolhesaplayici.repository.TrimRepository;
import com.yolhesaplayici.repository.UserVehicleRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InOrder;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.inOrder;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class UserVehicleServiceTest {

    private static final Long USER_ID = 7L;
    private static final Long VEHICLE_ID = 3L;

    @Mock
    private UserVehicleRepository userVehicleRepository;
    @Mock
    private TrimRepository trimRepository;
    @Mock
    private AppSettingsService appSettingsService;

    private UserVehicleService service;

    @BeforeEach
    void setUp() {
        service = new UserVehicleService(userVehicleRepository, trimRepository, new FuelTypeValidator(),
                appSettingsService);
    }

    @Test
    void setPrimaryKeepsVehicleThatIsAlreadyPrimary() {
        UserVehicle vehicle = vehicle(USER_ID, true);
        when(userVehicleRepository.findById(VEHICLE_ID)).thenReturn(Optional.of(vehicle));

        UserVehicle result = service.setPrimary(USER_ID, VEHICLE_ID);

        assertSame(vehicle, result);
        assertTrue(result.getIsPrimary());
        verify(userVehicleRepository, never()).clearPrimaryForUser(any());
    }

    @Test
    void setPrimaryClearsOthersFirst() {
        UserVehicle vehicle = vehicle(USER_ID, false);
        when(userVehicleRepository.findById(VEHICLE_ID)).thenReturn(Optional.of(vehicle));
        when(userVehicleRepository.save(vehicle)).thenReturn(vehicle);

        assertTrue(service.setPrimary(USER_ID, VEHICLE_ID).getIsPrimary());

        InOrder order = inOrder(userVehicleRepository);
        order.verify(userVehicleRepository).clearPrimaryForUser(USER_ID);
        order.verify(userVehicleRepository).save(vehicle);
    }

    @Test
    void setPrimaryRejectsVehicleOfAnotherUser() {
        when(userVehicleRepository.findById(VEHICLE_ID)).thenReturn(Optional.of(vehicle(99L, true)));

        assertThrows(ResourceNotFoundException.class, () -> service.setPrimary(USER_ID, VEHICLE_ID));
        verify(userVehicleRepository, never()).clearPrimaryForUser(any());
    }

    @Test
    void vehicleLimitComesFromSettings() {
        when(appSettingsService.get(AppSettingKey.MAX_VEHICLES)).thenReturn(2);
        when(userVehicleRepository.countByUserId(USER_ID)).thenReturn(2L);

        VehicleLimitExceededException ex = assertThrows(VehicleLimitExceededException.class,
                () -> service.addVehicle(USER_ID, dieselUpdates(null, null, null)));

        assertEquals("En fazla 2 araç ekleyebilirsiniz", ex.getMessage());
        verify(userVehicleRepository, never()).save(any());
    }

    @Test
    void addRejectsPercentTogetherWithCustomValue() {
        when(appSettingsService.get(AppSettingKey.MAX_VEHICLES)).thenReturn(5);
        when(trimRepository.findById(1L)).thenReturn(Optional.of(dieselTrim()));

        assertThrows(IllegalArgumentException.class,
                () -> service.addVehicle(USER_ID, dieselUpdates("10", "5.00", null)));
        assertThrows(IllegalArgumentException.class,
                () -> service.addVehicle(USER_ID, dieselUpdates("10", null, "4.00")));
        verify(userVehicleRepository, never()).save(any());
    }

    @Test
    void updateRejectsPercentTogetherWithCustomValue() {
        UserVehicle existing = vehicle(USER_ID, true);
        existing.setTrim(dieselTrim());
        when(userVehicleRepository.findById(VEHICLE_ID)).thenReturn(Optional.of(existing));

        assertThrows(IllegalArgumentException.class,
                () -> service.updateVehicle(USER_ID, VEHICLE_ID, dieselUpdates("10", "5.00", null)));
        assertNull(existing.getConsumptionAdjustmentPercent());
        verify(userVehicleRepository, never()).save(any());
    }

    @Test
    void updateSwitchesConsumptionModeAndKeepsTrim() {
        UserVehicle existing = vehicle(USER_ID, true);
        Trim trim = dieselTrim();
        existing.setTrim(trim);
        existing.setNickname("Eski ad");
        existing.setConsumptionAdjustmentPercent(BigDecimal.TEN);
        when(userVehicleRepository.findById(VEHICLE_ID)).thenReturn(Optional.of(existing));
        when(userVehicleRepository.save(existing)).thenReturn(existing);

        UserVehicle result = service.updateVehicle(USER_ID, VEHICLE_ID, dieselUpdates(null, "5.00", null));

        assertNull(result.getConsumptionAdjustmentPercent());
        assertEquals(new BigDecimal("5.00"), result.getCustomConsumptionCityL100km());
        assertNull(result.getNickname()); // gönderilmeyen alan temizlenir
        assertSame(trim, result.getTrim());
    }

    @Test
    void deletingPrimaryPromotesOldestRemainingVehicle() {
        UserVehicle primary = vehicle(USER_ID, true);
        UserVehicle oldest = vehicle(USER_ID, false);
        when(userVehicleRepository.findById(VEHICLE_ID)).thenReturn(Optional.of(primary));
        when(userVehicleRepository.findFirstByUserIdOrderByCreatedAtAsc(USER_ID)).thenReturn(Optional.of(oldest));

        service.deleteVehicle(USER_ID, VEHICLE_ID);

        assertTrue(oldest.getIsPrimary());
        InOrder order = inOrder(userVehicleRepository);
        order.verify(userVehicleRepository).delete(primary);
        order.verify(userVehicleRepository).save(oldest);
    }

    @Test
    void deletingNonPrimaryChangesNothingElse() {
        UserVehicle vehicle = vehicle(USER_ID, false);
        when(userVehicleRepository.findById(VEHICLE_ID)).thenReturn(Optional.of(vehicle));

        service.deleteVehicle(USER_ID, VEHICLE_ID);

        verify(userVehicleRepository).delete(vehicle);
        verify(userVehicleRepository, never()).save(any());
    }

    private static Trim dieselTrim() {
        Trim trim = new Trim();
        trim.setId(1L);
        trim.setEngineFuelType("diesel");
        return trim;
    }

    private static UserVehicle dieselUpdates(String percent, String city, String highway) {
        UserVehicle vehicle = new UserVehicle();
        vehicle.setTrim(dieselTrim());
        vehicle.setActiveFuelType("diesel");
        vehicle.setConsumptionAdjustmentPercent(percent == null ? null : new BigDecimal(percent));
        vehicle.setCustomConsumptionCityL100km(city == null ? null : new BigDecimal(city));
        vehicle.setCustomConsumptionHighwayL100km(highway == null ? null : new BigDecimal(highway));
        return vehicle;
    }

    private static UserVehicle vehicle(Long userId, boolean primary) {
        UserVehicle vehicle = new UserVehicle();
        vehicle.setId(VEHICLE_ID);
        vehicle.setUserId(userId);
        vehicle.setIsPrimary(primary);
        return vehicle;
    }
}
