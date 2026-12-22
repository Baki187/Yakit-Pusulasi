package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.ApproveSuggestionRequestDto;
import com.yolhesaplayici.dto.AuditDetails;
import com.yolhesaplayici.dto.RejectSuggestionRequestDto;
import com.yolhesaplayici.dto.TrimRequestDto;
import com.yolhesaplayici.dto.VehicleSuggestionRequestDto;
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
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.NullSource;
import org.junit.jupiter.params.provider.ValueSource;
import org.mapstruct.factory.Mappers;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.context.ApplicationEventPublisher;

import java.math.BigDecimal;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class VehicleSuggestionServiceTest {

    private static final Long USER_ID = 7L;
    private static final Long REVIEWER_ID = 2L;
    private static final Long SUGGESTION_ID = 3L;

    @Mock
    private VehicleSuggestionRepository suggestionRepository;
    @Mock
    private BrandRepository brandRepository;
    @Mock
    private CarModelRepository carModelRepository;
    @Mock
    private TrimRepository trimRepository;
    @Mock
    private UserRepository userRepository;
    @Mock
    private AuditService auditService;
    @Mock
    private ApplicationEventPublisher eventPublisher;

    private VehicleSuggestionService service;

    @BeforeEach
    void setUp() {
        service = new VehicleSuggestionService(suggestionRepository, brandRepository, carModelRepository,
                trimRepository, userRepository, new TrimDataValidator(), auditService,
                Mappers.getMapper(VehicleMapper.class), eventPublisher);
    }

    @Test
    void sixthPendingSuggestionIsRejected() {
        when(suggestionRepository.countByUserIdAndStatus(USER_ID, "pending")).thenReturn(5L);

        assertThrows(SuggestionLimitExceededException.class, () -> service.submit(USER_ID, suggestionRequest()));
        verify(suggestionRepository, never()).save(any());
    }

    @Test
    void fifthPendingSuggestionIsSavedForTheUser() {
        when(suggestionRepository.countByUserIdAndStatus(USER_ID, "pending")).thenReturn(4L);
        when(suggestionRepository.save(any())).thenAnswer(invocation -> {
            VehicleSuggestion saved = invocation.getArgument(0);
            assertEquals(USER_ID, saved.getUserId());
            return saved;
        });

        var response = service.submit(USER_ID, suggestionRequest());

        assertEquals("pending", response.status());
        assertEquals("Togg", response.brandName());
    }

    @ParameterizedTest
    @ValueSource(strings = {"approved", "rejected"})
    void reviewedSuggestionCannotBeReviewedAgain(String status) {
        when(suggestionRepository.findByIdForUpdate(SUGGESTION_ID)).thenReturn(Optional.of(suggestion(status)));

        assertThrows(SuggestionAlreadyReviewedException.class,
                () -> service.approve(REVIEWER_ID, SUGGESTION_ID, approveRequest("petrol")));
        assertThrows(SuggestionAlreadyReviewedException.class,
                () -> service.reject(REVIEWER_ID, SUGGESTION_ID, new RejectSuggestionRequestDto("Not")));
        verifyNoInteractions(brandRepository, carModelRepository, trimRepository, auditService, eventPublisher);
    }

    @ParameterizedTest
    @NullSource
    @ValueSource(strings = {"", "  "})
    void rejectRequiresNote(String note) {
        assertThrows(IllegalArgumentException.class,
                () -> service.reject(REVIEWER_ID, SUGGESTION_ID, new RejectSuggestionRequestDto(note)));
        verifyNoInteractions(suggestionRepository, auditService);
    }

    @Test
    void rejectStoresReviewerAndRecordsAudit() {
        VehicleSuggestion suggestion = suggestion("pending");
        when(suggestionRepository.findByIdForUpdate(SUGGESTION_ID)).thenReturn(Optional.of(suggestion));

        service.reject(REVIEWER_ID, SUGGESTION_ID, new RejectSuggestionRequestDto("Katalogda var"));

        assertEquals("rejected", suggestion.getStatus());
        assertEquals("Katalogda var", suggestion.getAdminNote());
        assertEquals(REVIEWER_ID, suggestion.getReviewedBy());
        assertNotNull(suggestion.getReviewedAt());
        verify(auditService).record("SUGGESTION_REJECTED", REVIEWER_ID,
                new AuditTarget("vehicle_suggestion", SUGGESTION_ID.toString()), AuditDetails.named("Togg T10X"));
        verify(eventPublisher).publishEvent(new SuggestionReviewedEvent(
                SUGGESTION_ID, USER_ID, false, "Togg", "T10X", null, "Katalogda var"));
    }

    @Test
    void suggestionOfDeletedAccountPublishesNoEvent() {
        VehicleSuggestion suggestion = suggestion("pending");
        suggestion.setUserId(null);
        when(suggestionRepository.findByIdForUpdate(SUGGESTION_ID)).thenReturn(Optional.of(suggestion));

        service.reject(REVIEWER_ID, SUGGESTION_ID, new RejectSuggestionRequestDto("Katalogda var"));

        verifyNoInteractions(eventPublisher);
    }

    @Test
    void approveValidatesTrimBeforeTouchingCatalog() {
        VehicleSuggestion suggestion = suggestion("pending");
        when(suggestionRepository.findByIdForUpdate(SUGGESTION_ID)).thenReturn(Optional.of(suggestion));

        // Elektrikli araçta menzil zorunlu, istekte yok
        assertThrows(IllegalArgumentException.class,
                () -> service.approve(REVIEWER_ID, SUGGESTION_ID, approveRequest("electric")));
        assertEquals("pending", suggestion.getStatus());
        verifyNoInteractions(brandRepository, carModelRepository, trimRepository, auditService, eventPublisher);
    }

    @Test
    void unknownSuggestionIsNotFound() {
        when(suggestionRepository.findByIdForUpdate(SUGGESTION_ID)).thenReturn(Optional.empty());

        assertThrows(ResourceNotFoundException.class,
                () -> service.approve(REVIEWER_ID, SUGGESTION_ID, approveRequest("petrol")));
    }

    @ParameterizedTest
    @ValueSource(strings = {"", "PENDING", "silinmis"})
    void unknownStatusFilterIsRejected(String status) {
        assertThrows(IllegalArgumentException.class, () -> service.list(status, 0, 20));
        verifyNoInteractions(suggestionRepository);
    }

    private static VehicleSuggestion suggestion(String status) {
        VehicleSuggestion suggestion = new VehicleSuggestion();
        suggestion.setId(SUGGESTION_ID);
        suggestion.setUserId(USER_ID);
        suggestion.setBrandName("Togg");
        suggestion.setModelName("T10X");
        suggestion.setStatus(status);
        return suggestion;
    }

    private static VehicleSuggestionRequestDto suggestionRequest() {
        return new VehicleSuggestionRequestDto(" Togg ", "T10X", 2024, null, "electric", null);
    }

    private static ApproveSuggestionRequestDto approveRequest(String fuelType) {
        TrimRequestDto trim = new TrimRequestDto("Donanım", 2024, null, null, fuelType,
                BigDecimal.valueOf(7), BigDecimal.valueOf(5), null, null, null);
        return new ApproveSuggestionRequestDto("Marka", null, "Model", trim, null);
    }
}
