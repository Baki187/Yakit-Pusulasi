package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AdminTollPointDto;
import com.yolhesaplayici.dto.AdminTollRoadDto;
import com.yolhesaplayici.dto.AdminTollsResponseDto;
import com.yolhesaplayici.dto.AuditDetails;
import com.yolhesaplayici.dto.TollPointRequestDto;
import com.yolhesaplayici.dto.TollRoadRequestDto;
import com.yolhesaplayici.entity.TollPoint;
import com.yolhesaplayici.entity.TollRoad;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.exception.InvalidFieldException;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.exception.TollNameExistsException;
import com.yolhesaplayici.mapper.TollMapper;
import com.yolhesaplayici.repository.TollPointRepository;
import com.yolhesaplayici.repository.TollRoadRepository;
import com.yolhesaplayici.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/** Geçiş tarifesi yönetimi. Güncelleme tam değiştirmedir; silme kaydı pasif yapar. */
@Service
@RequiredArgsConstructor
public class TollAdminService {

    private final TollPointRepository tollPointRepository;
    private final TollRoadRepository tollRoadRepository;
    private final UserRepository userRepository;
    private final TollTariffCache tollTariffCache;
    private final AuditService auditService;
    private final TollMapper tollMapper;
    private final Clock clock;

    @Transactional(readOnly = true)
    public AdminTollsResponseDto list() {
        List<TollPoint> points = tollPointRepository.findAllByOrderByNameAsc();
        List<TollRoad> roads = tollRoadRepository.findAllByOrderByNameAsc();
        List<Long> updaterIds = Stream.concat(
                        points.stream().map(TollPoint::getUpdatedBy), roads.stream().map(TollRoad::getUpdatedBy))
                .filter(Objects::nonNull).distinct().toList();
        Map<Long, User> updaters = userRepository.findAllById(updaterIds).stream()
                .collect(Collectors.toMap(User::getId, Function.identity()));
        return new AdminTollsResponseDto(
                points.stream().map(point -> tollMapper.toAdminDto(point, updaters.get(point.getUpdatedBy()))).toList(),
                roads.stream().map(road -> tollMapper.toAdminDto(road, updaters.get(road.getUpdatedBy()))).toList());
    }

    // ---- Köprü ve tünel ----

    @Transactional
    public AdminTollPointDto createPoint(Long actorId, TollPointRequestDto request) {
        if (tollPointRepository.existsByNameIgnoreCase(request.name())) {
            throw new TollNameExistsException();
        }
        return savePoint(actorId, new TollPoint(), request);
    }

    @Transactional
    public AdminTollPointDto updatePoint(Long actorId, Long id, TollPointRequestDto request) {
        TollPoint point = findPoint(id);
        if (tollPointRepository.existsByNameIgnoreCaseAndIdNot(request.name(), id)) {
            throw new TollNameExistsException();
        }
        return savePoint(actorId, point, request);
    }

    @Transactional
    public void deactivatePoint(Long actorId, Long id) {
        TollPoint point = findPoint(id);
        point.setActive(false);
        point.setUpdatedAt(LocalDateTime.now(clock));
        point.setUpdatedBy(actorId);
        tollPointRepository.save(point);
        recordChange(actorId, AuditTarget.tollPoint(id), AuditDetails.deleted(point.getName()));
    }

    // ---- Otoyol ----

    @Transactional
    public AdminTollRoadDto createRoad(Long actorId, TollRoadRequestDto request) {
        if (tollRoadRepository.existsByNameIgnoreCase(request.name())) {
            throw new TollNameExistsException();
        }
        return saveRoad(actorId, new TollRoad(), request);
    }

    @Transactional
    public AdminTollRoadDto updateRoad(Long actorId, Long id, TollRoadRequestDto request) {
        TollRoad road = findRoad(id);
        if (tollRoadRepository.existsByNameIgnoreCaseAndIdNot(request.name(), id)) {
            throw new TollNameExistsException();
        }
        return saveRoad(actorId, road, request);
    }

    @Transactional
    public void deactivateRoad(Long actorId, Long id) {
        TollRoad road = findRoad(id);
        road.setActive(false);
        road.setUpdatedAt(LocalDateTime.now(clock));
        road.setUpdatedBy(actorId);
        tollRoadRepository.save(road);
        recordChange(actorId, AuditTarget.tollRoad(id), AuditDetails.deleted(road.getName()));
    }

    private AdminTollPointDto savePoint(Long actorId, TollPoint point, TollPointRequestDto request) {
        boolean created = point.getId() == null;
        tollMapper.update(request, point);
        point.setUpdatedAt(LocalDateTime.now(clock));
        point.setUpdatedBy(actorId);
        TollPoint saved = tollPointRepository.save(point);
        recordChange(actorId, AuditTarget.tollPoint(saved.getId()), savedDetails(created, saved.getName()));
        return tollMapper.toAdminDto(saved, findUpdater(actorId));
    }

    private AdminTollRoadDto saveRoad(Long actorId, TollRoad road, TollRoadRequestDto request) {
        boolean created = road.getId() == null;
        tollMapper.update(request, road);
        // Yuvarlanmış değerlerle: yuvarlanınca eşitlenen sınırlar da reddedilir
        requireMatchable(road);
        requireOrdered(road.getMinLat(), road.getMaxLat(), "minLat");
        requireOrdered(road.getMinLng(), road.getMaxLng(), "minLng");
        road.setUpdatedAt(LocalDateTime.now(clock));
        road.setUpdatedBy(actorId);
        TollRoad saved = tollRoadRepository.save(road);
        recordChange(actorId, AuditTarget.tollRoad(saved.getId()), savedDetails(created, saved.getName()));
        return tollMapper.toAdminDto(saved, findUpdater(actorId));
    }

    private static void requireMatchable(TollRoad road) {
        if (TollCalculator.parseCodes(road.getRoadRef()).isEmpty() && road.getNamePattern() == null) {
            throw new InvalidFieldException("roadRef", "Yol kodu veya ad kalıbı girilmelidir");
        }
    }

    private static void requireOrdered(BigDecimal min, BigDecimal max, String field) {
        if (min != null && max != null && min.compareTo(max) >= 0) {
            throw new InvalidFieldException(field, "Alt sınır üst sınırdan küçük olmalıdır");
        }
    }

    private static AuditDetails savedDetails(boolean created, String name) {
        return created ? AuditDetails.created(name) : AuditDetails.updated(name);
    }

    private void recordChange(Long actorId, AuditTarget target, AuditDetails details) {
        tollTariffCache.evict();
        auditService.record(AuditActions.TOLL_UPDATED, actorId, target, details);
    }

    private User findUpdater(Long actorId) {
        return userRepository.findById(actorId).orElse(null);
    }

    private TollPoint findPoint(Long id) {
        return tollPointRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Geçiş tarifesi bulunamadı: " + id));
    }

    private TollRoad findRoad(Long id) {
        return tollRoadRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Otoyol tarifesi bulunamadı: " + id));
    }
}
