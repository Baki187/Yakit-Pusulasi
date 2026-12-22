package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.GeoPointDto;
import com.yolhesaplayici.dto.RouteCostResponseDto;
import com.yolhesaplayici.dto.RouteRecalculateResponseDto;
import com.yolhesaplayici.dto.SavedRouteRequestDto;
import com.yolhesaplayici.dto.SavedRouteResponseDto;
import com.yolhesaplayici.dto.SavedRouteSummaryDto;
import com.yolhesaplayici.entity.SavedRoute;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.exception.RouteLimitExceededException;
import com.yolhesaplayici.exception.RouteNameExistsException;
import com.yolhesaplayici.exception.RouteVehicleMissingException;
import com.yolhesaplayici.mapper.SavedRouteMapper;
import com.yolhesaplayici.repository.SavedRouteRepository;
import com.yolhesaplayici.repository.UserRepository;
import com.yolhesaplayici.security.AuthenticatedUser;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Clock;
import java.time.LocalDateTime;
import java.util.List;

/** Kullanıcının kayıtlı rotaları. Konum ve etiketler loglanmaz. */
@Service
@RequiredArgsConstructor
public class SavedRouteService {

    private static final int MAX_ROUTES_PER_USER = 50;
    private static final int MONEY_SCALE = 2;
    private static final BigDecimal WEEKS_PER_YEAR = BigDecimal.valueOf(52);
    private static final BigDecimal MONTHS_PER_YEAR = BigDecimal.valueOf(12);

    private final SavedRouteRepository savedRouteRepository;
    private final UserRepository userRepository;
    private final UserVehicleService userVehicleService;
    private final CalculationEngineService calculationEngineService;
    private final SavedRouteMapper savedRouteMapper;
    private final AppSettingsService appSettingsService;
    private final Clock clock;

    @Transactional(readOnly = true)
    public List<SavedRouteSummaryDto> list(Long userId, String q) {
        String retention = userRepository.findById(userId).orElseThrow(SavedRouteService::userNotFound)
                .getRouteRetention();
        return savedRouteRepository.search(userId, q == null ? "" : q.strip()).stream()
                .map(route -> savedRouteMapper.toSummaryDto(route, expiresAt(route.getLastUsedAt(), retention)))
                .toList();
    }

    @Transactional(readOnly = true)
    public SavedRouteResponseDto get(Long userId, Long routeId) {
        SavedRoute route = findRoute(userId, routeId);
        return toResponseDto(route, userRepository.findById(userId).orElseThrow(SavedRouteService::userNotFound));
    }

    @Transactional
    public SavedRouteResponseDto create(Long userId, SavedRouteRequestDto request) {
        appSettingsService.requireStopLimit(request.stops().size());
        User user = lockUser(userId);
        if (savedRouteRepository.countByUserId(userId) >= MAX_ROUTES_PER_USER) {
            throw new RouteLimitExceededException();
        }
        if (savedRouteRepository.existsByUserIdAndNameIgnoreCase(userId, request.name())) {
            throw new RouteNameExistsException();
        }
        SavedRoute route = new SavedRoute();
        route.setUserId(userId);
        LocalDateTime now = LocalDateTime.now(clock);
        route.setCreatedAt(now);
        return save(user, route, request, now);
    }

    /** Tam değiştirme: gönderilmeyen isteğe bağlı alan temizlenir, duraklar baştan yazılır. */
    @Transactional
    public SavedRouteResponseDto update(Long userId, Long routeId, SavedRouteRequestDto request) {
        appSettingsService.requireStopLimit(request.stops().size());
        User user = lockUser(userId);
        SavedRoute route = findRoute(userId, routeId);
        if (savedRouteRepository.existsByUserIdAndNameIgnoreCaseAndIdNot(userId, request.name(), routeId)) {
            throw new RouteNameExistsException();
        }
        return save(user, route, request, LocalDateTime.now(clock));
    }

    @Transactional
    public void delete(Long userId, Long routeId) {
        savedRouteRepository.delete(findRoute(userId, routeId));
    }

    /**
     * Rotayı güncel fiyatla hesaplar. Bilerek tek işlem (transaction) değildir: dış rota servisi beklenirken
     * işlem açık tutulmaz. Hesaplama başarısızsa son kullanım tarihi değişmez.
     *
     * @param userVehicleId null ise rotanın aracı kullanılır; verilen araç rotaya kaydedilmez
     */
    public RouteRecalculateResponseDto recalculate(AuthenticatedUser user, Long routeId, Long userVehicleId) {
        SavedRoute route = findRoute(user.id(), routeId);
        Long vehicleId = userVehicleId;
        if (vehicleId == null) {
            if (route.getUserVehicle() == null) {
                throw new RouteVehicleMissingException();
            }
            vehicleId = route.getUserVehicle().getId();
        }
        RouteCostResponseDto result = calculationEngineService.calculateSavedRoute(
                savedRouteMapper.toCalculationRequest(route, vehicleId), user);
        savedRouteRepository.touch(routeId, LocalDateTime.now(clock));
        return new RouteRecalculateResponseDto(result, monthlyCost(result.totalCostTl(), route.getDaysPerWeek()));
    }

    /** {@code toplam × haftalık gün × 52 / 12}; gün sayısı yoksa null */
    static BigDecimal monthlyCost(BigDecimal totalCostTl, Short daysPerWeek) {
        if (daysPerWeek == null) {
            return null;
        }
        return totalCostTl.multiply(BigDecimal.valueOf(daysPerWeek)).multiply(WEEKS_PER_YEAR)
                .divide(MONTHS_PER_YEAR, MONEY_SCALE, RoundingMode.HALF_UP);
    }

    /** Rotanın silineceği tarih; süresiz saklamada null. Süreler SavedRouteRepository.deleteExpired ile aynıdır. */
    static LocalDateTime expiresAt(LocalDateTime lastUsedAt, String routeRetention) {
        return switch (routeRetention) {
            case "1m" -> lastUsedAt.plusMonths(1);
            case "3m" -> lastUsedAt.plusMonths(3);
            case "12m" -> lastUsedAt.plusMonths(12);
            case "unlimited" -> null;
            default -> throw new IllegalStateException("Bilinmeyen saklama süresi: " + routeRetention);
        };
    }

    private SavedRouteResponseDto save(User user, SavedRoute route, SavedRouteRequestDto request, LocalDateTime now) {
        route.setUserVehicle(request.userVehicleId() == null ? null
                : userVehicleService.getVehicleOwnedBy(user.getId(), request.userVehicleId()));
        savedRouteMapper.update(request, route);
        route.setUpdatedAt(now);
        route.setLastUsedAt(now);

        // Eski duraklar önce silinir: aynı sıra numarasıyla yenisi eklenirse tekillik kısıtı bozulurdu
        route.getStops().clear();
        savedRouteRepository.saveAndFlush(route);
        List<GeoPointDto> stops = request.stops();
        for (int i = 0; i < stops.size(); i++) {
            route.getStops().add(savedRouteMapper.toStop(stops.get(i), route, i + 1));
        }
        return toResponseDto(savedRouteRepository.saveAndFlush(route), user);
    }

    private SavedRouteResponseDto toResponseDto(SavedRoute route, User user) {
        return savedRouteMapper.toResponseDto(route, expiresAt(route.getLastUsedAt(), user.getRouteRetention()));
    }

    /** Aynı kullanıcının eşzamanlı kayıtları sıraya girer: rota sınırı ve ad kuralı aşılamaz. */
    private User lockUser(Long userId) {
        return userRepository.findWithLockById(userId).orElseThrow(SavedRouteService::userNotFound);
    }

    /** Rota yoksa veya başkasınınsa aynı 404: rotanın varlığı sızmaz. */
    private SavedRoute findRoute(Long userId, Long routeId) {
        return savedRouteRepository.findOwned(routeId, userId)
                .orElseThrow(() -> new ResourceNotFoundException("Rota bulunamadı: " + routeId));
    }

    private static ResourceNotFoundException userNotFound() {
        return new ResourceNotFoundException("Kullanıcı bulunamadı");
    }
}
