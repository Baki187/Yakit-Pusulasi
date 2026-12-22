package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AdminStatsDto;
import com.yolhesaplayici.dto.DailyCountDto;
import com.yolhesaplayici.dto.TopVehicleDto;
import com.yolhesaplayici.exception.InvalidFieldException;
import com.yolhesaplayici.repository.RouteCalculationRepository;
import com.yolhesaplayici.repository.UserRepository;
import com.yolhesaplayici.repository.VehicleSuggestionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/** Yönetim panelinin toplu sayıları. Satırlar veritabanında sayılır; gün sınırı sunucu saatidir. */
@Service
@RequiredArgsConstructor
public class AdminStatsService {

    private static final int MIN_DAYS = 7;
    private static final int MAX_DAYS = 90;
    private static final int NEW_USER_DAYS = 7;
    private static final int TOP_VEHICLE_COUNT = 5;

    private final UserRepository userRepository;
    private final VehicleSuggestionRepository suggestionRepository;
    private final RouteCalculationRepository routeCalculationRepository;
    private final Clock clock;

    /** @param days bugün dahil son kaç gün */
    @Transactional(readOnly = true)
    public AdminStatsDto getStats(int days) {
        if (days < MIN_DAYS || days > MAX_DAYS) {
            throw new InvalidFieldException("days",
                    "Gün sayısı " + MIN_DAYS + "-" + MAX_DAYS + " arasında olmalıdır");
        }
        LocalDate today = LocalDate.now(clock);
        LocalDate firstDay = today.minusDays(days - 1L);
        LocalDateTime since = firstDay.atStartOfDay();
        LocalDateTime until = today.plusDays(1).atStartOfDay();

        List<DailyCountDto> daily = fillDays(firstDay, today, routeCalculationRepository.countByDay(since, until));
        List<TopVehicleDto> topVehicles = routeCalculationRepository.findTopVehicles(
                since, until, PageRequest.of(0, TOP_VEHICLE_COUNT));
        return new AdminStatsDto(
                userRepository.count(),
                userRepository.countByCreatedAtGreaterThanEqual(today.minusDays(NEW_USER_DAYS - 1L).atStartOfDay()),
                userRepository.countByStatus("blocked"),
                suggestionRepository.countByStatus("pending"),
                daily.get(daily.size() - 1).count(),
                daily.stream().mapToLong(DailyCountDto::count).sum(),
                days, daily, topVehicles);
    }

    /** Veritabanı yalnızca hesaplama olan günleri döndürür; aradaki günler 0 ile tamamlanır. */
    static List<DailyCountDto> fillDays(LocalDate firstDay, LocalDate lastDay, List<DailyCountDto> counts) {
        Map<LocalDate, Long> byDate = counts.stream()
                .collect(Collectors.toMap(DailyCountDto::date, DailyCountDto::count));
        return firstDay.datesUntil(lastDay.plusDays(1))
                .map(date -> new DailyCountDto(date, byDate.getOrDefault(date, 0L)))
                .toList();
    }
}
