package com.yolhesaplayici.service;

import com.fasterxml.jackson.annotation.JsonProperty;
import com.yolhesaplayici.dto.FuelPriceUpdateItemDto;
import com.yolhesaplayici.exception.FuelSyncUnavailableException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.web.client.RestTemplate;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;
import java.util.Objects;
import java.util.Set;
import java.util.stream.Stream;

/**
 * İsteğe bağlı otomatik fiyat kaynağı (CollectAPI): benzin, motorin ve LPG. Elektrik fiyatı kaynakta yoktur.
 * Yalnızca {@code collectapi.key} tanımlıysa istek atar.
 */
@Slf4j
@Service
public class FuelPriceSyncService {

    private static final String PRICES_PATH = "/gasPrice/turkeyPrice";
    /** Fiyatı esas alınan markalar; listede yoksa ilk sıradaki marka kullanılır. */
    private static final Set<String> REFERENCE_BRANDS = Set.of("opet", "petrol ofisi", "po");
    private static final BigDecimal MAX_PRICE = BigDecimal.valueOf(1000);
    private static final int PRICE_SCALE = 3;

    private final RestTemplate restTemplate;
    private final HttpEntity<Void> externalRequest;
    private final FuelPriceService fuelPriceService;
    private final String baseUrl;
    private final String apiKey;

    public FuelPriceSyncService(RestTemplate restTemplate, HttpEntity<Void> externalRequest,
                                FuelPriceService fuelPriceService,
                                @Value("${collectapi.base-url}") String baseUrl,
                                @Value("${collectapi.key}") String apiKey) {
        this.restTemplate = restTemplate;
        this.externalRequest = externalRequest;
        this.fuelPriceService = fuelPriceService;
        this.baseUrl = baseUrl;
        this.apiKey = apiKey.strip();
    }

    // Kaynak yanıtının kullanılan alanları; fiyatlar sayı veya metin ("52,45") gelebilir
    private record SourceResponse(boolean success, List<BrandPrices> result) {}

    private record BrandPrices(
            @JsonProperty("marka") String brand,
            @JsonProperty("benzin") String petrol,
            @JsonProperty("motorin") String diesel,
            @JsonProperty("lpg") String lpg) {}

    public boolean isEnabled() {
        return !apiKey.isEmpty();
    }

    @EventListener(ApplicationReadyEvent.class)
    public void syncOnStartup() {
        if (isEnabled() && fuelPriceService.hasStalePrice()) {
            syncInBackground();
        }
    }

    @Scheduled(cron = "0 0 8 * * *", zone = "Europe/Istanbul")
    public void syncDaily() {
        if (isEnabled()) {
            syncInBackground();
        }
    }

    /**
     * Fiyatları kaynaktan alıp yazar. Dış istek veritabanı transaction'ı dışındadır.
     *
     * @param triggeredBy elle tetikleyen yönetici; zamanlanmış çalışmada null
     * @throws FuelSyncUnavailableException kaynak kapalı, ulaşılamıyor veya kullanılabilir fiyat vermiyor
     */
    public void sync(Long triggeredBy) {
        if (!isEnabled()) {
            throw new FuelSyncUnavailableException();
        }
        BrandPrices prices = referencePrices(fetch());
        List<FuelPriceUpdateItemDto> items = Stream.of(
                        toItem("petrol", prices.petrol()),
                        toItem("diesel", prices.diesel()),
                        toItem("lpg", prices.lpg()))
                .filter(Objects::nonNull)
                .toList();
        if (items.isEmpty()) {
            throw unavailable("geçerli fiyat yok");
        }
        fuelPriceService.updateFromSource(triggeredBy, items);
        log.info("{} yakıt türünün fiyatı otomatik kaynaktan güncellendi", items.size());
    }

    private void syncInBackground() {
        try {
            sync(null);
        } catch (FuelSyncUnavailableException ex) {
            // Neden zaten loglandı; mevcut fiyatlar kullanılmaya devam eder
        }
    }

    private List<BrandPrices> fetch() {
        HttpHeaders headers = new HttpHeaders();
        headers.addAll(externalRequest.getHeaders());
        headers.set(HttpHeaders.AUTHORIZATION, "apikey " + apiKey);
        SourceResponse body;
        try {
            body = restTemplate.exchange(baseUrl + PRICES_PATH, HttpMethod.GET,
                    new HttpEntity<Void>(headers), SourceResponse.class).getBody();
        } catch (RestClientResponseException ex) {
            throw unavailable("HTTP " + ex.getStatusCode().value());
        } catch (RestClientException ex) {
            throw unavailable(ex.getClass().getSimpleName());
        }
        if (body == null || !body.success() || body.result() == null || body.result().isEmpty()) {
            throw unavailable("başarısız veya boş yanıt");
        }
        return body.result();
    }

    private static BrandPrices referencePrices(List<BrandPrices> brands) {
        return brands.stream()
                .filter(prices -> prices.brand() != null && REFERENCE_BRANDS.stream()
                        .anyMatch(name -> name.equalsIgnoreCase(prices.brand().strip())))
                .findFirst()
                .orElse(brands.get(0));
    }

    /** Okunamayan veya sınır dışı fiyat atlanır; o türün mevcut fiyatı korunur. */
    private static FuelPriceUpdateItemDto toItem(String fuelType, String text) {
        BigDecimal price = parsePrice(text);
        if (price == null) {
            log.warn("Otomatik kaynakta geçerli '{}' fiyatı yok", fuelType);
            return null;
        }
        return new FuelPriceUpdateItemDto(fuelType, price);
    }

    private static BigDecimal parsePrice(String text) {
        if (text == null) {
            return null;
        }
        try {
            BigDecimal price = new BigDecimal(text.strip().replace(',', '.'));
            if (price.compareTo(MAX_PRICE) > 0) {
                return null;
            }
            price = price.setScale(PRICE_SCALE, RoundingMode.HALF_UP);
            return price.signum() > 0 ? price : null;
        } catch (NumberFormatException ex) {
            return null;
        }
    }

    private static FuelSyncUnavailableException unavailable(String reason) {
        log.warn("Otomatik fiyat kaynağı kullanılamadı: {}", reason);
        return new FuelSyncUnavailableException();
    }
}
