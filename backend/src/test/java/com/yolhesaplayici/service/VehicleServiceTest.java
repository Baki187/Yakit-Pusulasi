package com.yolhesaplayici.service;

import com.yolhesaplayici.entity.Brand;
import com.yolhesaplayici.entity.CarModel;
import com.yolhesaplayici.entity.Trim;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.repository.BrandRepository;
import com.yolhesaplayici.repository.CarModelRepository;
import com.yolhesaplayici.repository.TrimRepository;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoMoreInteractions;
import static org.mockito.Mockito.when;

/**
 * Sıralamayı veritabanı yapar: testler servisin sıralı sorguyu kullandığını ve gelen sırayı bozmadığını doğrular.
 */
class VehicleServiceTest {

    private static final long MISSING_ID = 999_999L;

    private final BrandRepository brandRepository = mock(BrandRepository.class);
    private final CarModelRepository carModelRepository = mock(CarModelRepository.class);
    private final TrimRepository trimRepository = mock(TrimRepository.class);
    private final VehicleService service = new VehicleService(brandRepository, carModelRepository, trimRepository);

    @Test
    void brandsAreSortedByName() {
        when(brandRepository.findAllByOrderByNameAsc()).thenReturn(List.of(brand("Audi"), brand("BMW"), brand("Fiat")));

        assertEquals(List.of("Audi", "BMW", "Fiat"),
                service.getAllBrands().stream().map(Brand::getName).toList());
    }

    @Test
    void modelsAreSortedByName() {
        when(brandRepository.existsById(1L)).thenReturn(true);
        when(carModelRepository.findByBrandIdOrderByNameAsc(1L)).thenReturn(List.of(model("Egea"), model("Panda")));

        assertEquals(List.of("Egea", "Panda"),
                service.getModelsByBrand(1L).stream().map(CarModel::getName).toList());
    }

    @Test
    void trimsAreSortedByYearDescendingThenName() {
        when(carModelRepository.existsById(2L)).thenReturn(true);
        when(trimRepository.findByModelIdOrderByYearDescTrimNameAsc(2L)).thenReturn(List.of(
                trim(2024, "Easy"), trim(2024, "Urban"), trim(2021, "Cross")));

        assertEquals(List.of("2024 Easy", "2024 Urban", "2021 Cross"), service.getTrimsByModel(2L).stream()
                .map(trim -> trim.getYear() + " " + trim.getTrimName()).toList());
    }

    @Test
    void trimIsFoundById() {
        Trim trim = trim(2024, "Easy");
        when(trimRepository.findById(3L)).thenReturn(Optional.of(trim));

        assertSame(trim, service.getTrimById(3L));
    }

    /** Olmayan marka boş liste değil, 404 olmalıdır. */
    @Test
    void modelsOfMissingBrandAreNotFound() {
        assertThrows(ResourceNotFoundException.class, () -> service.getModelsByBrand(MISSING_ID));

        verify(brandRepository).existsById(MISSING_ID);
        verifyNoMoreInteractions(carModelRepository);
    }

    /** Olmayan model boş liste değil, 404 olmalıdır. */
    @Test
    void trimsOfMissingModelAreNotFound() {
        assertThrows(ResourceNotFoundException.class, () -> service.getTrimsByModel(MISSING_ID));

        verify(carModelRepository).existsById(MISSING_ID);
        verifyNoMoreInteractions(trimRepository);
    }

    @Test
    void missingTrimIsNotFound() {
        when(trimRepository.findById(MISSING_ID)).thenReturn(Optional.empty());

        assertThrows(ResourceNotFoundException.class, () -> service.getTrimById(MISSING_ID));
    }

    private static Brand brand(String name) {
        Brand brand = new Brand();
        brand.setName(name);
        return brand;
    }

    private static CarModel model(String name) {
        CarModel model = new CarModel();
        model.setName(name);
        return model;
    }

    private static Trim trim(int year, String name) {
        Trim trim = new Trim();
        trim.setYear(year);
        trim.setTrimName(name);
        return trim;
    }
}
