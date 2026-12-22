package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AdminStatsDto;
import com.yolhesaplayici.dto.DailyCountDto;
import com.yolhesaplayici.exception.InvalidFieldException;
import com.yolhesaplayici.repository.RouteCalculationRepository;
import com.yolhesaplayici.repository.UserRepository;
import com.yolhesaplayici.repository.VehicleSuggestionRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class AdminStatsServiceTest {

    private final UserRepository users = mock(UserRepository.class);
    private final RouteCalculationRepository calculations = mock(RouteCalculationRepository.class);
    private final AdminStatsService service = new AdminStatsService(users, mock(VehicleSuggestionRepository.class),
            calculations, Clock.fixed(Instant.parse("2026-03-02T10:00:00Z"), ZoneOffset.UTC));

    @Test
    void emptyDaysAreFilledWithZero() {
        when(calculations.countByDay(LocalDateTime.of(2026, 2, 24, 0, 0), LocalDateTime.of(2026, 3, 3, 0, 0)))
                .thenReturn(List.of(new DailyCountDto(LocalDate.of(2026, 3, 2), 4),
                        new DailyCountDto(LocalDate.of(2026, 2, 26), 2)));
        when(users.countByCreatedAtGreaterThanEqual(LocalDateTime.of(2026, 2, 24, 0, 0))).thenReturn(3L);

        AdminStatsDto stats = service.getStats(7);

        assertEquals(List.of("2026-02-24 0", "2026-02-25 0", "2026-02-26 2", "2026-02-27 0", "2026-02-28 0",
                        "2026-03-01 0", "2026-03-02 4"),
                stats.dailyCalculations().stream().map(day -> day.date() + " " + day.count()).toList());
        assertEquals(4, stats.calculationsToday());
        assertEquals(6, stats.calculationsInPeriod());
        assertEquals(3, stats.newUsersLast7Days());
    }

    @ParameterizedTest
    @ValueSource(ints = {7, 30, 90})
    void seriesHasOneEntryPerDay(int days) {
        assertEquals(days, service.getStats(days).dailyCalculations().size());
    }

    @ParameterizedTest
    @ValueSource(ints = {-1, 0, 6, 91})
    void daysOutsideRangeAreRejected(int days) {
        assertEquals("days",
                assertThrows(InvalidFieldException.class, () -> service.getStats(days)).getField());
    }
}
