package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.UserVehicle;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.repository.TrimRepository;
import com.yolhesaplayici.repository.UserVehicleRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InOrder;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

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

    private UserVehicleService service;

    @BeforeEach
    void setUp() {
        service = new UserVehicleService(userVehicleRepository, trimRepository, new FuelTypeValidator());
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

    private static UserVehicle vehicle(Long userId, boolean primary) {
        UserVehicle vehicle = new UserVehicle();
        vehicle.setId(VEHICLE_ID);
        vehicle.setUserId(userId);
        vehicle.setIsPrimary(primary);
        return vehicle;
    }
}
