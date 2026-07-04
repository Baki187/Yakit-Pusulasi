package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.FuelPrice;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.repository.FuelPriceRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
@Slf4j
public class FuelPriceService {

    private final FuelPriceRepository fuelPriceRepository;

    public List<FuelPrice> getAllPrices() {
        return fuelPriceRepository.findAll();
    }

    public FuelPrice getPriceByType(String fuelType) {
        return fuelPriceRepository.findByFuelType(fuelType)
                .orElseThrow(() -> new ResourceNotFoundException("Yakıt türü bulunamadı: " + fuelType));
    }

    /**
     * CollectAPI entegrasyonu ileride buraya eklenecek.
     * Şu an her gün saat 08:00'de çalışır ama sadece log basar.
     * CollectAPI key varsa gerçek istek atılacak.
     */
    @Scheduled(cron = "0 0 8 * * *")
    @Transactional
    public void scheduledPriceUpdate() {
        log.info("Yakıt fiyatı güncelleme görevi çalıştı. CollectAPI entegrasyonu henüz aktif değil.");
        // TODO: CollectAPI key varsa burada gerçek HTTP isteği yapılacak
        // Şimdilik fiyatlar manuel admin güncellemesi ile değiştirilebilir.
    }
}
