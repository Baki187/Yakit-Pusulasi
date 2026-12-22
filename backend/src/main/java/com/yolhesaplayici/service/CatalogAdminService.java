package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AuditDetails;
import com.yolhesaplayici.dto.BrandRequestDto;
import com.yolhesaplayici.dto.CarModelRequestDto;
import com.yolhesaplayici.dto.TrimRequestDto;
import com.yolhesaplayici.entity.Brand;
import com.yolhesaplayici.entity.CarModel;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.exception.CatalogDuplicateException;
import com.yolhesaplayici.exception.CatalogInUseException;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.mapper.VehicleMapper;
import com.yolhesaplayici.repository.BrandRepository;
import com.yolhesaplayici.repository.CarModelRepository;
import com.yolhesaplayici.repository.TrimRepository;
import com.yolhesaplayici.repository.UserVehicleRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Katalog yönetimi. Marka silinince modelleri, model silinince donanımları da silinir
 * (veritabanında ON DELETE CASCADE); kullanıcı aracında kullanılan kayıt silinemez.
 */
@Service
@RequiredArgsConstructor
public class CatalogAdminService {

    private final BrandRepository brandRepository;
    private final CarModelRepository carModelRepository;
    private final TrimRepository trimRepository;
    private final UserVehicleRepository userVehicleRepository;
    private final TrimDataValidator trimDataValidator;
    private final AuditService auditService;
    private final VehicleMapper vehicleMapper;

    // ---- Marka ----

    @Transactional
    public Brand createBrand(Long actorId, BrandRequestDto request) {
        String name = request.name().strip();
        if (brandRepository.existsByNameIgnoreCase(name)) {
            throw new CatalogDuplicateException();
        }
        return saveBrand(actorId, new Brand(), name, request.country());
    }

    @Transactional
    public Brand updateBrand(Long actorId, Long id, BrandRequestDto request) {
        Brand brand = findBrand(id);
        String name = request.name().strip();
        if (brandRepository.existsByNameIgnoreCaseAndIdNot(name, id)) {
            throw new CatalogDuplicateException();
        }
        return saveBrand(actorId, brand, name, request.country());
    }

    @Transactional
    public void deleteBrand(Long actorId, Long id) {
        Brand brand = findBrand(id);
        if (userVehicleRepository.existsByTrim_Model_Brand_Id(id)) {
            throw new CatalogInUseException();
        }
        brandRepository.delete(brand);
        recordChange(actorId, AuditTarget.brand(id), AuditDetails.deleted(brand.getName()));
    }

    // ---- Model ----

    @Transactional
    public CarModel createModel(Long actorId, Long brandId, CarModelRequestDto request) {
        CarModel model = new CarModel();
        model.setBrand(findBrand(brandId));
        String name = request.name().strip();
        if (carModelRepository.existsByBrandIdAndNameIgnoreCase(brandId, name)) {
            throw new CatalogDuplicateException();
        }
        return saveModel(actorId, model, name, request);
    }

    @Transactional
    public CarModel updateModel(Long actorId, Long id, CarModelRequestDto request) {
        CarModel model = findModel(id);
        String name = request.name().strip();
        if (carModelRepository.existsByBrandIdAndNameIgnoreCaseAndIdNot(model.getBrand().getId(), name, id)) {
            throw new CatalogDuplicateException();
        }
        return saveModel(actorId, model, name, request);
    }

    @Transactional
    public void deleteModel(Long actorId, Long id) {
        CarModel model = findModel(id);
        if (userVehicleRepository.existsByTrim_Model_Id(id)) {
            throw new CatalogInUseException();
        }
        carModelRepository.delete(model);
        recordChange(actorId, AuditTarget.model(id), AuditDetails.deleted(nameOf(model)));
    }

    // ---- Donanım ----

    @Transactional
    public Trim createTrim(Long actorId, Long modelId, TrimRequestDto request) {
        Trim trim = new Trim();
        trim.setModel(findModel(modelId));
        trim.setDataSource("manual");
        trim.setVerified(true);
        return saveTrim(actorId, trim, request);
    }

    /**
     * Veri kaynağı ve doğrulama bilgisi kaydın nereden geldiğini gösterir; güncellemede değişmez.
     * Kullanıcı aracındaki donanımın yakıt türü değişmez: araçların aktif yakıt türü geçersiz kalırdı.
     */
    @Transactional
    public Trim updateTrim(Long actorId, Long id, TrimRequestDto request) {
        Trim trim = findTrim(id);
        if (!trim.getEngineFuelType().equals(request.engineFuelType()) && userVehicleRepository.existsByTrimId(id)) {
            throw new CatalogInUseException(
                    "Bu donanım kullanıcı araçlarında kullanıldığı için yakıt türü değiştirilemez.");
        }
        return saveTrim(actorId, trim, request);
    }

    @Transactional
    public void deleteTrim(Long actorId, Long id) {
        Trim trim = findTrim(id);
        if (userVehicleRepository.existsByTrimId(id)) {
            throw new CatalogInUseException();
        }
        trimRepository.delete(trim);
        recordChange(actorId, AuditTarget.trim(id), AuditDetails.deleted(nameOf(trim)));
    }

    private Brand saveBrand(Long actorId, Brand brand, String name, String country) {
        boolean created = brand.getId() == null;
        brand.setName(name);
        brand.setCountry(country);
        Brand saved = brandRepository.save(brand);
        recordChange(actorId, AuditTarget.brand(saved.getId()), savedDetails(created, name));
        return saved;
    }

    private CarModel saveModel(Long actorId, CarModel model, String name, CarModelRequestDto request) {
        trimDataValidator.validateModelYears(request.startYear(), request.endYear());
        boolean created = model.getId() == null;
        model.setName(name);
        model.setStartYear(request.startYear());
        model.setEndYear(request.endYear());
        CarModel saved = carModelRepository.save(model);
        recordChange(actorId, AuditTarget.model(saved.getId()), savedDetails(created, nameOf(saved)));
        return saved;
    }

    private Trim saveTrim(Long actorId, Trim trim, TrimRequestDto request) {
        trimDataValidator.validate(request);
        boolean created = trim.getId() == null;
        vehicleMapper.updateTrim(request, trim);
        Trim saved = trimRepository.save(trim);
        recordChange(actorId, AuditTarget.trim(saved.getId()), savedDetails(created, nameOf(saved)));
        return saved;
    }

    private void recordChange(Long actorId, AuditTarget target, AuditDetails details) {
        auditService.record(AuditActions.CATALOG_CHANGED, actorId, target, details);
    }

    private static AuditDetails savedDetails(boolean created, String name) {
        return created ? AuditDetails.created(name) : AuditDetails.updated(name);
    }

    // Denetim kaydındaki adlar tek başına anlaşılmalıdır: kayıt silinince hedef kimliğinden ada ulaşılamaz

    private static String nameOf(CarModel model) {
        return model.getBrand().getName() + " " + model.getName();
    }

    private static String nameOf(Trim trim) {
        return trim.getTrimName() == null ? trim.catalogName() : trim.catalogName() + " " + trim.getTrimName();
    }

    private Brand findBrand(Long id) {
        return brandRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Marka bulunamadı: " + id));
    }

    private CarModel findModel(Long id) {
        return carModelRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Model bulunamadı: " + id));
    }

    private Trim findTrim(Long id) {
        return trimRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Donanım bulunamadı: " + id));
    }
}
