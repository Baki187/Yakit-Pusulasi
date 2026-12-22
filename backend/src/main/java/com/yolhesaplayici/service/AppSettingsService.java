package com.yolhesaplayici.service;

import com.github.benmanes.caffeine.cache.Cache;
import com.github.benmanes.caffeine.cache.Caffeine;
import com.yolhesaplayici.dto.AdminSettingDto;
import com.yolhesaplayici.dto.AppConfigDto;
import com.yolhesaplayici.dto.AuditDetails;
import com.yolhesaplayici.dto.SettingUpdateItemDto;
import com.yolhesaplayici.entity.AppSetting;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.exception.InvalidFieldException;
import com.yolhesaplayici.mapper.AppSettingMapper;
import com.yolhesaplayici.repository.AppSettingRepository;
import com.yolhesaplayici.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.Collection;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.function.Function;
import java.util.stream.Collectors;

/** Yöneticinin değiştirebildiği uygulama ayarları. Değerler 10 dakika bellekte tutulur; değişiklik hemen geçerlidir. */
@Slf4j
@Service
@RequiredArgsConstructor
public class AppSettingsService {

    private static final Duration TTL = Duration.ofMinutes(10);
    private static final String CACHE_KEY = "settings";

    private final AppSettingRepository appSettingRepository;
    private final UserRepository userRepository;
    private final AuditService auditService;
    private final AppSettingMapper appSettingMapper;
    private final Clock clock;

    private final Cache<String, Map<AppSettingKey, Integer>> cache =
            Caffeine.newBuilder().expireAfterWrite(TTL).maximumSize(1).build();

    /** Geçerli değer; tablodaki değer eksik veya geçersizse varsayılan. */
    public int get(AppSettingKey key) {
        return cache.get(CACHE_KEY, ignored -> load()).get(key);
    }

    public AppConfigDto getAppConfig() {
        return new AppConfigDto(get(AppSettingKey.MAX_VEHICLES), get(AppSettingKey.MAX_STOPS));
    }

    public void requireStopLimit(int stopCount) {
        int limit = get(AppSettingKey.MAX_STOPS);
        if (stopCount > limit) {
            throw new InvalidFieldException("stops", "En fazla " + limit + " ara durak eklenebilir");
        }
    }

    @Transactional(readOnly = true)
    public List<AdminSettingDto> list() {
        return toDtos(appSettingRepository.findAll());
    }

    /** Ayarların tümü geçerliyse kaydeder; değeri aynı kalan ayar değişmiş sayılmaz. */
    @Transactional
    public List<AdminSettingDto> update(Long actorId, List<SettingUpdateItemDto> items) {
        Map<AppSettingKey, Integer> changes = validate(items);
        Map<String, AppSetting> stored = byKey(appSettingRepository.findAllForUpdate());
        changes.forEach((key, value) -> {
            AppSetting setting = stored.computeIfAbsent(key.getKey(), AppSettingsService::newSetting);
            if (value.toString().equals(setting.getSettingValue())) {
                return;
            }
            int oldValue = effectiveValue(key, setting);
            setting.setSettingValue(value.toString());
            setting.setUpdatedAt(LocalDateTime.now(clock));
            setting.setUpdatedBy(actorId);
            appSettingRepository.save(setting);
            auditService.record(AuditActions.SETTING_CHANGED, actorId, AuditTarget.setting(key.getKey()),
                    AuditDetails.changed(String.valueOf(oldValue), value.toString()));
        });
        evict();
        return toDtos(stored.values());
    }

    /**
     * Açık bir işlem varsa işlem tamamlanınca temizler: daha erken temizlenseydi eşzamanlı bir istek
     * eski değeri yeniden önbelleğe alabilirdi.
     */
    public void evict() {
        if (!TransactionSynchronizationManager.isSynchronizationActive()) {
            cache.invalidate(CACHE_KEY);
            return;
        }
        TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
            @Override
            public void afterCommit() {
                cache.invalidate(CACHE_KEY);
            }
        });
    }

    private Map<AppSettingKey, Integer> load() {
        Map<String, AppSetting> stored = byKey(appSettingRepository.findAll());
        Map<AppSettingKey, Integer> values = new EnumMap<>(AppSettingKey.class);
        for (AppSettingKey key : AppSettingKey.values()) {
            values.put(key, effectiveValue(key, stored.get(key.getKey())));
        }
        return values;
    }

    private static int effectiveValue(AppSettingKey key, AppSetting setting) {
        Integer value = parse(setting == null ? null : setting.getSettingValue());
        if (value == null || !key.allows(value)) {
            log.warn("'{}' ayarı eksik veya geçersiz, varsayılan {} kullanılıyor", key.getKey(), key.getDefaultValue());
            return key.getDefaultValue();
        }
        return value;
    }

    private static Integer parse(String text) {
        if (text == null) {
            return null;
        }
        try {
            return Integer.valueOf(text);
        } catch (NumberFormatException ex) {
            return null;
        }
    }

    private static Map<AppSettingKey, Integer> validate(List<SettingUpdateItemDto> items) {
        Map<AppSettingKey, Integer> changes = new EnumMap<>(AppSettingKey.class);
        for (SettingUpdateItemDto item : items) {
            AppSettingKey key = AppSettingKey.of(item.key())
                    .orElseThrow(() -> new InvalidFieldException(item.key(), "Bilinmeyen ayar"));
            if (changes.put(key, validValue(key, item.value())) != null) {
                throw new InvalidFieldException(key.getKey(), "Her ayar en çok bir kez gönderilebilir");
            }
        }
        return changes;
    }

    private static int validValue(AppSettingKey key, BigDecimal value) {
        try {
            int number = value.intValueExact();
            if (key.allows(number)) {
                return number;
            }
        } catch (ArithmeticException ex) {
            // Ondalıklı veya çok büyük sayı: aşağıdaki hatayla reddedilir
        }
        throw new InvalidFieldException(key.getKey(),
                "Değer " + key.getMin() + "-" + key.getMax() + " arasında bir tam sayı olmalıdır");
    }

    private List<AdminSettingDto> toDtos(Collection<AppSetting> settings) {
        Map<String, AppSetting> stored = byKey(settings);
        List<Long> updaterIds = settings.stream().map(AppSetting::getUpdatedBy)
                .filter(Objects::nonNull).distinct().toList();
        Map<Long, User> updaters = userRepository.findAllById(updaterIds).stream()
                .collect(Collectors.toMap(User::getId, Function.identity()));
        return Arrays.stream(AppSettingKey.values()).map(key -> {
            AppSetting setting = stored.get(key.getKey());
            User updater = setting == null ? null : updaters.get(setting.getUpdatedBy());
            return appSettingMapper.toDto(key, effectiveValue(key, setting), setting, updater);
        }).toList();
    }

    private static Map<String, AppSetting> byKey(Collection<AppSetting> settings) {
        return settings.stream().collect(Collectors.toMap(AppSetting::getSettingKey, Function.identity()));
    }

    /** Satırı silinmiş ayar, ilk değişiklikte yeniden oluşturulur. */
    private static AppSetting newSetting(String key) {
        AppSetting setting = new AppSetting();
        setting.setSettingKey(key);
        return setting;
    }
}
