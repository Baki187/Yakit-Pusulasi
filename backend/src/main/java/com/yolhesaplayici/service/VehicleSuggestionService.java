package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AdminSuggestionDto;
import com.yolhesaplayici.dto.ApproveSuggestionRequestDto;
import com.yolhesaplayici.dto.AuditDetails;
import com.yolhesaplayici.dto.PageResponseDto;
import com.yolhesaplayici.dto.RejectSuggestionRequestDto;
import com.yolhesaplayici.dto.VehicleSuggestionRequestDto;
import com.yolhesaplayici.dto.VehicleSuggestionResponseDto;
import com.yolhesaplayici.entity.Brand;
import com.yolhesaplayici.entity.CarModel;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.entity.VehicleSuggestion;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.exception.SuggestionAlreadyReviewedException;
import com.yolhesaplayici.exception.SuggestionLimitExceededException;
import com.yolhesaplayici.mapper.VehicleMapper;
import com.yolhesaplayici.repository.BrandRepository;
import com.yolhesaplayici.repository.CarModelRepository;
import com.yolhesaplayici.repository.TrimRepository;
import com.yolhesaplayici.repository.UserRepository;
import com.yolhesaplayici.repository.VehicleSuggestionRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/** Katalogda olmayan araç önerileri: gönderme, listeleme ve yönetici incelemesi. */
@Service
@RequiredArgsConstructor
public class VehicleSuggestionService {

    private static final String PENDING = "pending";
    private static final String APPROVED = "approved";
    private static final String REJECTED = "rejected";
    private static final String ALL = "all";
    private static final Set<String> STATUS_FILTERS = Set.of(PENDING, APPROVED, REJECTED, ALL);
    private static final int MAX_PENDING_PER_USER = 5;
    private static final int MAX_PAGE_SIZE = 100;
    private static final Sort OLDEST_FIRST = Sort.by("submittedAt", "id");

    private final VehicleSuggestionRepository suggestionRepository;
    private final BrandRepository brandRepository;
    private final CarModelRepository carModelRepository;
    private final TrimRepository trimRepository;
    private final UserRepository userRepository;
    private final TrimDataValidator trimDataValidator;
    private final AuditService auditService;
    private final VehicleMapper vehicleMapper;
    private final ApplicationEventPublisher eventPublisher;

    @Transactional
    public VehicleSuggestionResponseDto submit(Long userId, VehicleSuggestionRequestDto request) {
        if (suggestionRepository.countByUserIdAndStatus(userId, PENDING) >= MAX_PENDING_PER_USER) {
            throw new SuggestionLimitExceededException();
        }
        VehicleSuggestion suggestion = vehicleMapper.toEntity(request);
        suggestion.setUserId(userId);
        suggestion.setBrandName(request.brandName().strip());
        suggestion.setModelName(request.modelName().strip());
        return vehicleMapper.toSuggestionDto(suggestionRepository.save(suggestion));
    }

    @Transactional(readOnly = true)
    public List<VehicleSuggestionResponseDto> listOwn(Long userId) {
        return vehicleMapper.toSuggestionDtoList(suggestionRepository.findByUserIdOrderBySubmittedAtDesc(userId));
    }

    // ---- Yönetici ----

    @Transactional(readOnly = true)
    public PageResponseDto<AdminSuggestionDto> list(String status, int page, int size) {
        if (!STATUS_FILTERS.contains(status)) {
            throw new IllegalArgumentException("Durum 'pending', 'approved', 'rejected' veya 'all' olmalıdır");
        }
        if (page < 0) {
            throw new IllegalArgumentException("Sayfa numarası negatif olamaz");
        }
        if (size < 1 || size > MAX_PAGE_SIZE) {
            throw new IllegalArgumentException("Sayfa boyutu 1-" + MAX_PAGE_SIZE + " arasında olmalıdır");
        }
        Pageable pageable = PageRequest.of(page, size, OLDEST_FIRST);
        Page<VehicleSuggestion> suggestions = ALL.equals(status)
                ? suggestionRepository.findAll(pageable)
                : suggestionRepository.findByStatus(status, pageable);
        Map<Long, User> users = usersOf(suggestions.getContent());
        return PageResponseDto.of(suggestions.map(suggestion -> toAdminDto(suggestion, users)));
    }

    /** Donanımı kataloğa ekler; marka ve model adla bulunur, yoksa oluşturulur. */
    @Transactional
    public AdminSuggestionDto approve(Long reviewerId, Long id, ApproveSuggestionRequestDto request) {
        VehicleSuggestion suggestion = findPendingForUpdate(id);
        trimDataValidator.validate(request.trim());

        Brand brand = findOrCreateBrand(request.brandName().strip(), request.brandCountry());
        CarModel model = findOrCreateModel(brand, request.modelName().strip());
        Trim trim = new Trim();
        trim.setModel(model);
        trim.setDataSource("user");
        trim.setVerified(true);
        vehicleMapper.updateTrim(request.trim(), trim);

        suggestion.setApprovedTrimId(trimRepository.save(trim).getId());
        AdminSuggestionDto result =
                review(suggestion, reviewerId, APPROVED, request.adminNote(), AuditActions.SUGGESTION_APPROVED);
        publishReviewed(suggestion, brand.getName(), model.getName());
        return result;
    }

    @Transactional
    public AdminSuggestionDto reject(Long reviewerId, Long id, RejectSuggestionRequestDto request) {
        if (request.adminNote() == null || request.adminNote().isBlank()) {
            throw new IllegalArgumentException("adminNote: ret için yönetici notu zorunludur");
        }
        VehicleSuggestion suggestion = findPendingForUpdate(id);
        AdminSuggestionDto result =
                review(suggestion, reviewerId, REJECTED, request.adminNote(), AuditActions.SUGGESTION_REJECTED);
        publishReviewed(suggestion, suggestion.getBrandName(), suggestion.getModelName());
        return result;
    }

    /** Hesabı silinmiş kullanıcının önerisi olay üretmez. */
    private void publishReviewed(VehicleSuggestion suggestion, String brandName, String modelName) {
        if (suggestion.getUserId() == null) {
            return;
        }
        eventPublisher.publishEvent(new SuggestionReviewedEvent(suggestion.getId(), suggestion.getUserId(),
                APPROVED.equals(suggestion.getStatus()), brandName, modelName,
                suggestion.getApprovedTrimId(), suggestion.getAdminNote()));
    }

    private AdminSuggestionDto review(VehicleSuggestion suggestion, Long reviewerId, String status, String adminNote,
                                      String auditAction) {
        suggestion.setStatus(status);
        suggestion.setAdminNote(adminNote);
        suggestion.setReviewedBy(reviewerId);
        suggestion.setReviewedAt(LocalDateTime.now());
        suggestionRepository.save(suggestion);
        auditService.record(auditAction, reviewerId, AuditTarget.vehicleSuggestion(suggestion.getId()),
                AuditDetails.named(suggestion.getBrandName() + " " + suggestion.getModelName()));
        return toAdminDto(suggestion, usersOf(List.of(suggestion)));
    }

    private VehicleSuggestion findPendingForUpdate(Long id) {
        VehicleSuggestion suggestion = suggestionRepository.findByIdForUpdate(id)
                .orElseThrow(() -> new ResourceNotFoundException("Öneri bulunamadı: " + id));
        if (!PENDING.equals(suggestion.getStatus())) {
            throw new SuggestionAlreadyReviewedException();
        }
        return suggestion;
    }

    private Brand findOrCreateBrand(String name, String country) {
        return brandRepository.findByNameIgnoreCase(name).orElseGet(() -> {
            Brand brand = new Brand();
            brand.setName(name);
            brand.setCountry(country);
            return brandRepository.save(brand);
        });
    }

    private CarModel findOrCreateModel(Brand brand, String name) {
        return carModelRepository.findByBrandIdAndNameIgnoreCase(brand.getId(), name).orElseGet(() -> {
            CarModel model = new CarModel();
            model.setBrand(brand);
            model.setName(name);
            return carModelRepository.save(model);
        });
    }

    /** Gönderen ve inceleyen hesaplar satır satır değil, topluca okunur. */
    private Map<Long, User> usersOf(List<VehicleSuggestion> suggestions) {
        Set<Long> ids = suggestions.stream()
                .flatMap(suggestion -> Stream.of(suggestion.getUserId(), suggestion.getReviewedBy()))
                .filter(Objects::nonNull)
                .collect(Collectors.toSet());
        return userRepository.findAllById(ids).stream().collect(Collectors.toMap(User::getId, Function.identity()));
    }

    private AdminSuggestionDto toAdminDto(VehicleSuggestion suggestion, Map<Long, User> users) {
        return vehicleMapper.toAdminSuggestionDto(suggestion,
                users.get(suggestion.getUserId()), users.get(suggestion.getReviewedBy()));
    }
}
