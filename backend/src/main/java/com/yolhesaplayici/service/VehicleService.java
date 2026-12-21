package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.TrimSearchResultDto;
import com.yolhesaplayici.entity.Brand;
import com.yolhesaplayici.entity.CarModel;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.repository.BrandRepository;
import com.yolhesaplayici.repository.CarModelRepository;
import com.yolhesaplayici.repository.TrimRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;

import java.util.List;

/** Katalog okuma: marka, model, donanım listeleri ve arama. */
@Service
@RequiredArgsConstructor
public class VehicleService {

    private static final int MIN_QUERY_LENGTH = 2;
    private static final int MAX_QUERY_LENGTH = 100;
    private static final int MAX_SEARCH_RESULTS = 20;

    private final BrandRepository brandRepository;
    private final CarModelRepository carModelRepository;
    private final TrimRepository trimRepository;

    public List<Brand> getAllBrands() {
        return brandRepository.findAllByOrderByNameAsc();
    }

    public List<CarModel> getModelsByBrand(Long brandId) {
        if (!brandRepository.existsById(brandId)) {
            throw new ResourceNotFoundException("Marka bulunamadı: " + brandId);
        }
        return carModelRepository.findByBrandIdOrderByNameAsc(brandId);
    }

    public List<Trim> getTrimsByModel(Long modelId) {
        if (!carModelRepository.existsById(modelId)) {
            throw new ResourceNotFoundException("Model bulunamadı: " + modelId);
        }
        return trimRepository.findByModelIdOrderByYearDescTrimNameAsc(modelId);
    }

    public Trim getTrimById(Long trimId) {
        return trimRepository.findById(trimId)
                .orElseThrow(() -> new ResourceNotFoundException("Trim bulunamadı: " + trimId));
    }

    /** Marka, model veya donanım adında geçen metni arar (büyük/küçük harf duyarsız). */
    public List<TrimSearchResultDto> search(String q) {
        String query = q.strip();
        if (query.length() < MIN_QUERY_LENGTH || query.length() > MAX_QUERY_LENGTH) {
            throw new IllegalArgumentException(
                    "Arama metni " + MIN_QUERY_LENGTH + "-" + MAX_QUERY_LENGTH + " karakter olmalıdır");
        }
        return trimRepository.search(escapeLike(query), PageRequest.of(0, MAX_SEARCH_RESULTS));
    }

    /** Aranan metindeki % ve _ joker sayılmaz. */
    private static String escapeLike(String text) {
        return text.replace("!", "!!").replace("%", "!%").replace("_", "!_");
    }
}
