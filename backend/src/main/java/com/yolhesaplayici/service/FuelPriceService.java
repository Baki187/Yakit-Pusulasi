package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.FuelPriceUpdateRequestDto;
import com.yolhesaplayici.entity.FuelPrice;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.repository.FuelPriceRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.http.*;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.client.RestTemplate;

import java.math.BigDecimal;
import java.time.Duration;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

@Service
@RequiredArgsConstructor
@Slf4j
public class FuelPriceService {

    private final FuelPriceRepository fuelPriceRepository;
    private final RestTemplate restTemplate;

    @Value("${collectapi.key:}")
    private String collectApiKey;

    @Value("${fuel.price.max-age-days:7}")
    private int maxAgeDays;

    /** Fiyat tanımlı süreden (varsayılan 7 gün) eskiyse veya tarihi yoksa güncel sayılmaz. */
    public boolean isStale(FuelPrice price) {
        if (price.getUpdatedAt() == null) return true;
        return Duration.between(price.getUpdatedAt(), LocalDateTime.now()).toDays() >= maxAgeDays;
    }

    /**
     * Uygulama açılışında fiyatları hemen güncellemeye çalışır (sabah 08:00'i beklemeden)
     * ve hâlâ eski kalan fiyatları loglar.
     */
    @EventListener(ApplicationReadyEvent.class)
    @Transactional
    public void syncOnStartup() {
        syncFuelPrices();
        for (FuelPrice fp : fuelPriceRepository.findAll()) {
            if (isStale(fp)) {
                log.warn("'{}' fiyatı güncel değil (son güncelleme: {}). Admin API ile güncelleyin: PUT /api/admin/fuel/prices",
                        fp.getFuelType(), fp.getUpdatedAt());
            }
        }
    }

    public List<FuelPrice> getAllPrices() {
        return fuelPriceRepository.findAll();
    }

    public FuelPrice getPriceByType(String fuelType) {
        return fuelPriceRepository.findByFuelType(fuelType)
                .orElseThrow(() -> new ResourceNotFoundException("Yakıt türü bulunamadı: " + fuelType));
    }

    @Scheduled(cron = "0 0 8 * * *")
    @Transactional
    public void scheduledPriceUpdate() {
        log.info("Planlanmış yakıt fiyatı güncelleme görevi tetiklendi.");
        syncFuelPrices();
    }

    @Transactional
    public List<FuelPrice> syncFuelPricesManual() {
        log.info("Manuel tetiklenen yakıt fiyatı senkronizasyonu çalıştı.");
        return syncFuelPrices();
    }

    @Transactional
    public List<FuelPrice> updateFuelPrices(List<FuelPriceUpdateRequestDto> dtos) {
        for (FuelPriceUpdateRequestDto dto : dtos) {
            fuelPriceRepository.findByFuelType(dto.fuelType()).ifPresent(fp -> {
                fp.setPriceTl(dto.priceTl());
                fp.setUpdatedAt(LocalDateTime.now());
                fuelPriceRepository.save(fp);
            });
        }
        return fuelPriceRepository.findAll();
    }

    private List<FuelPrice> syncFuelPrices() {
        if (collectApiKey == null || collectApiKey.isBlank()) {
            log.warn("CollectAPI anahtarı (COLLECTAPI_KEY) tanımlanmadığı için otomatik akaryakıt fiyat güncellemesi yapılamadı.");
            return fuelPriceRepository.findAll();
        }

        try {
            String url = "https://api.collectapi.com/gasPrice/turkeyPrice";
            HttpHeaders headers = new HttpHeaders();
            headers.set("authorization", "apikey " + collectApiKey);
            headers.setContentType(MediaType.APPLICATION_JSON);
            HttpEntity<Void> entity = new HttpEntity<>(headers);

            ResponseEntity<Map> response = restTemplate.exchange(url, HttpMethod.GET, entity, Map.class);
            if (response.getStatusCode().is2xxSuccessful() && response.getBody() != null) {
                Map<String, Object> body = response.getBody();
                Boolean success = (Boolean) body.get("success");
                if (Boolean.TRUE.equals(success) && body.get("result") instanceof List) {
                    List<Map<String, Object>> results = (List<Map<String, Object>>) body.get("result");
                    if (!results.isEmpty()) {
                        // Opet veya PO'yu referans alalım, yoksa ilk sıradakini kullanalım
                        Map<String, Object> targetBrand = results.get(0);
                        for (Map<String, Object> brand : results) {
                            String marka = (String) brand.get("marka");
                            if (marka != null && (marka.equalsIgnoreCase("Opet") || marka.equalsIgnoreCase("Petrol Ofisi") || marka.equalsIgnoreCase("PO"))) {
                                targetBrand = brand;
                                break;
                            }
                        }

                        BigDecimal petrolPrice = parsePrice(targetBrand.get("benzin"));
                        BigDecimal dieselPrice = parsePrice(targetBrand.get("motorin"));
                        BigDecimal lpgPrice = parsePrice(targetBrand.get("lpg"));

                        updatePriceIfExists("petrol", petrolPrice);
                        updatePriceIfExists("diesel", dieselPrice);
                        updatePriceIfExists("lpg", lpgPrice);

                        // Not: CollectAPI elektrik (kWh) fiyatı vermez; elektrik yalnızca admin API ile güncellenir.
                        log.info("Yakıt fiyatları CollectAPI ile güncellendi (Referans Marka: {}). Benzin: {}, Motorin: {}, LPG: {}",
                                targetBrand.get("marka"), petrolPrice, dieselPrice, lpgPrice);
                    }
                } else {
                    log.warn("CollectAPI yanıtı başarısız döndü veya sonuç listesi boş: {}", body);
                }
            }
        } catch (Exception e) {
            log.error("CollectAPI yakıt fiyatları güncellenirken hata oluştu: ", e);
        }

        return fuelPriceRepository.findAll();
    }

    private BigDecimal parsePrice(Object val) {
        if (val == null) return null;
        try {
            if (val instanceof Number) {
                return BigDecimal.valueOf(((Number) val).doubleValue());
            }
            String str = val.toString().trim().replace(",", ".");
            return new BigDecimal(str);
        } catch (Exception e) {
            log.warn("Fiyat değeri ayrıştırılamadı: {}", val);
            return null;
        }
    }

    private void updatePriceIfExists(String fuelType, BigDecimal price) {
        if (price != null && price.compareTo(BigDecimal.ZERO) > 0) {
            fuelPriceRepository.findByFuelType(fuelType).ifPresent(fp -> {
                fp.setPriceTl(price);
                fp.setUpdatedAt(LocalDateTime.now());
                fuelPriceRepository.save(fp);
            });
        }
    }
}

