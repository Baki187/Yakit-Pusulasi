package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.SavedRoute;
import com.yolhesaplayici.exception.RoutingUnavailableException;
import com.yolhesaplayici.exception.RouteVehicleMissingException;
import com.yolhesaplayici.mapper.SavedRouteMapper;
import com.yolhesaplayici.repository.SavedRouteRepository;
import com.yolhesaplayici.repository.UserRepository;
import com.yolhesaplayici.security.AuthenticatedUser;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.LocalDateTime;
import java.util.Optional;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

class SavedRouteServiceTest {

    private static final AuthenticatedUser USER =
            new AuthenticatedUser(7L, "a@example.com", "Test", "USER", Set.of("ROUTE_OWN_MANAGE"));

    private final SavedRouteRepository repository = mock(SavedRouteRepository.class);
    private final CalculationEngineService engine = mock(CalculationEngineService.class);
    private final SavedRouteService service = new SavedRouteService(repository, mock(UserRepository.class),
            mock(UserVehicleService.class), engine, mock(SavedRouteMapper.class),
            mock(AppSettingsService.class), Clock.systemDefaultZone());

    @ParameterizedTest
    @CsvSource({"100.00, 5, 2166.67", "290.40, 1, 1258.40", "0.01, 1, 0.04", "0.00, 7, 0.00", "100.00, 7, 3033.33"})
    void monthlyCostIsTotalTimesDaysTimes52Over12(BigDecimal total, short days, BigDecimal expected) {
        assertEquals(expected, SavedRouteService.monthlyCost(total, days));
    }

    @Test
    void monthlyCostNeedsDaysPerWeek() {
        assertNull(SavedRouteService.monthlyCost(BigDecimal.TEN, null));
    }

    @ParameterizedTest
    @CsvSource({"1m, 2026-02-28T10:15", "3m, 2026-04-30T10:15", "12m, 2027-01-31T10:15"})
    void expiresAtAddsRetentionToLastUse(String retention, LocalDateTime expected) {
        assertEquals(expected, SavedRouteService.expiresAt(LocalDateTime.of(2026, 1, 31, 10, 15), retention));
    }

    @Test
    void unlimitedRetentionNeverExpires() {
        assertNull(SavedRouteService.expiresAt(LocalDateTime.now(), "unlimited"));
    }

    @Test
    void recalculateWithoutAnyVehicleDoesNotCallEngine() {
        when(repository.findOwned(3L, USER.id())).thenReturn(Optional.of(new SavedRoute()));

        assertThrows(RouteVehicleMissingException.class, () -> service.recalculate(USER, 3L, null));
        verifyNoInteractions(engine);
    }

    @Test
    void failedRecalculationDoesNotExtendRetention() {
        when(repository.findOwned(3L, USER.id())).thenReturn(Optional.of(new SavedRoute()));
        when(engine.calculateSavedRoute(any(), any())).thenThrow(new RoutingUnavailableException());

        assertThrows(RoutingUnavailableException.class, () -> service.recalculate(USER, 3L, 9L));
        verify(repository, never()).touch(any(), any());
    }
}
