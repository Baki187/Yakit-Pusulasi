package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.Brand;
import com.yolhesaplayici.entity.CarModel;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.VehicleSuggestion;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.repository.BrandRepository;
import com.yolhesaplayici.repository.CarModelRepository;
import com.yolhesaplayici.repository.TrimRepository;
import com.yolhesaplayici.repository.VehicleSuggestionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

@Service
@RequiredArgsConstructor
public class VehicleService {

    private final BrandRepository brandRepository;
    private final CarModelRepository carModelRepository;
    private final TrimRepository trimRepository;
    private final VehicleSuggestionRepository suggestionRepository;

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

    @Transactional
    public VehicleSuggestion submitSuggestion(VehicleSuggestion suggestion) {
        suggestion.setStatus("pending");
        suggestion.setSubmittedAt(LocalDateTime.now());
        return suggestionRepository.save(suggestion);
    }

    // ---- Admin ----

    public List<VehicleSuggestion> getPendingSuggestions() {
        return suggestionRepository.findByStatusOrderBySubmittedAtAsc("pending");
    }

    @Transactional
    public VehicleSuggestion approveSuggestion(Long id, String adminNote) {
        VehicleSuggestion s = suggestionRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Öneri bulunamadı: " + id));
        s.setStatus("approved");
        s.setAdminNote(adminNote);
        s.setReviewedAt(LocalDateTime.now());
        return suggestionRepository.save(s);
    }

    @Transactional
    public VehicleSuggestion rejectSuggestion(Long id, String adminNote) {
        VehicleSuggestion s = suggestionRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Öneri bulunamadı: " + id));
        s.setStatus("rejected");
        s.setAdminNote(adminNote);
        s.setReviewedAt(LocalDateTime.now());
        return suggestionRepository.save(s);
    }
}
