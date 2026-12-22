package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AdminFuelPriceDto;
import com.yolhesaplayici.dto.AuditDetails;
import com.yolhesaplayici.dto.FuelPriceResponseDto;
import com.yolhesaplayici.dto.FuelPriceUpdateItemDto;
import com.yolhesaplayici.entity.FuelPrice;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.mapper.FuelPriceMapper;
import com.yolhesaplayici.repository.FuelPriceRepository;
import com.yolhesaplayici.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.function.Function;
import java.util.stream.Collectors;

/** Ulusal yakıt fiyatları: okuma, eskime durumu ve güncelleme. Dört sabit satır vardır; satır eklenmez, silinmez. */
@Service
@RequiredArgsConstructor
public class FuelPriceService {

    private static final int PRICE_SCALE = 3;
    private static final List<String> DISPLAY_ORDER = List.of("petrol", "diesel", "lpg", "electric");

    private final FuelPriceRepository fuelPriceRepository;
    private final UserRepository userRepository;
    private final FuelPriceMapper fuelPriceMapper;
    private final AuditService auditService;
    private final AppSettingsService appSettingsService;
    private final ApplicationEventPublisher eventPublisher;

    public int getMaxAgeDays() {
        return appSettingsService.get(AppSettingKey.FUEL_PRICE_AGE_DAYS);
    }

    public boolean isStale(FuelPrice price) {
        return isStale(price.getUpdatedAt(), LocalDateTime.now(), getMaxAgeDays());
    }

    /** Tam {@code maxAgeDays} günlük fiyat hâlâ günceldir; bundan eskisi eskimiştir. */
    static boolean isStale(LocalDateTime updatedAt, LocalDateTime now, int maxAgeDays) {
        return updatedAt.isBefore(now.minusDays(maxAgeDays));
    }

    @Transactional(readOnly = true)
    public boolean hasStalePrice() {
        return fuelPriceRepository.findAll().stream().anyMatch(this::isStale);
    }

    @Transactional(readOnly = true)
    public List<FuelPriceResponseDto> getPrices() {
        return sortedPrices().stream().map(this::toDto).toList();
    }

    @Transactional(readOnly = true)
    public FuelPriceResponseDto getPrice(String fuelType) {
        return fuelPriceRepository.findByFuelType(fuelType)
                .map(this::toDto)
                .orElseThrow(() -> new ResourceNotFoundException("Yakıt türü bulunamadı"));
    }

    @Transactional(readOnly = true)
    public List<AdminFuelPriceDto> getAdminPrices() {
        List<FuelPrice> prices = sortedPrices();
        List<Long> updaterIds = prices.stream().map(FuelPrice::getUpdatedBy)
                .filter(Objects::nonNull).distinct().toList();
        Map<Long, User> updaters = userRepository.findAllById(updaterIds).stream()
                .collect(Collectors.toMap(User::getId, Function.identity()));
        return prices.stream()
                .map(price -> fuelPriceMapper.toAdminDto(price, isStale(price), updaters.get(price.getUpdatedBy())))
                .toList();
    }

    /** Yöneticinin girdiği fiyatlar. Aynı fiyat teyittir: tarih yenilenir, olay yayınlanmaz. */
    @Transactional
    public void update(Long adminId, List<FuelPriceUpdateItemDto> items) {
        apply(items, adminId, adminId);
    }

    /**
     * Otomatik kaynaktan gelen fiyatlar; satırda güncelleyen tutulmaz.
     *
     * @param triggeredBy elle tetikleyen yönetici (yalnızca denetim kaydı için); zamanlanmış çalışmada null
     */
    @Transactional
    public void updateFromSource(Long triggeredBy, List<FuelPriceUpdateItemDto> items) {
        apply(items, null, triggeredBy);
    }

    private void apply(List<FuelPriceUpdateItemDto> items, Long updatedBy, Long actorId) {
        LocalDateTime now = LocalDateTime.now();
        List<String> fuelTypes = items.stream().map(FuelPriceUpdateItemDto::fuelType).toList();
        for (FuelPrice price : fuelPriceRepository.findForUpdate(fuelTypes)) {
            BigDecimal oldPrice = price.getPriceTl();
            BigDecimal newPrice = priceOf(items, price.getFuelType());
            price.setPriceTl(newPrice);
            price.setUpdatedAt(now);
            price.setUpdatedBy(updatedBy);
            fuelPriceRepository.save(price);
            auditService.record(AuditActions.FUEL_PRICE_UPDATED, actorId, AuditTarget.fuelPrice(price.getFuelType()),
                    AuditDetails.changed(oldPrice.toPlainString(), newPrice.toPlainString()));
            if (oldPrice.compareTo(newPrice) != 0) {
                eventPublisher.publishEvent(
                        new FuelPriceChangedEvent(price.getFuelType(), oldPrice, newPrice, now));
            }
        }
    }

    private static BigDecimal priceOf(List<FuelPriceUpdateItemDto> items, String fuelType) {
        return items.stream()
                .filter(item -> item.fuelType().equals(fuelType))
                .findFirst().orElseThrow()
                .priceTl().setScale(PRICE_SCALE, RoundingMode.HALF_UP);
    }

    private FuelPriceResponseDto toDto(FuelPrice price) {
        return fuelPriceMapper.toDto(price, isStale(price));
    }

    private List<FuelPrice> sortedPrices() {
        return fuelPriceRepository.findAll().stream()
                .sorted(Comparator.comparingInt(price -> DISPLAY_ORDER.indexOf(price.getFuelType())))
                .toList();
    }
}
