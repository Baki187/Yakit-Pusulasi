package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AuditDetails;
import com.yolhesaplayici.entity.AuditLog;
import com.yolhesaplayici.repository.AuditLogRepository;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;

import java.lang.reflect.Field;
import java.lang.reflect.Modifier;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.Arrays;
import java.util.Set;
import java.util.stream.Collectors;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;

class DatabaseAuditServiceTest {

    private final AuditLogRepository repository = mock(AuditLogRepository.class);
    private final DatabaseAuditService service = new DatabaseAuditService(repository,
            Clock.fixed(Instant.parse("2026-12-22T10:00:00Z"), ZoneOffset.UTC));

    @Test
    void userEventTargetsTheUser() {
        service.record(AuditActions.TOKEN_REUSE_DETECTED, null, 7L);

        AuditLog saved = saved();
        assertEquals("TOKEN_REUSE_DETECTED", saved.getAction());
        assertNull(saved.getActorUserId());
        assertEquals("user", saved.getTargetType());
        assertEquals("7", saved.getTargetId());
        assertNull(saved.getDetails());
        assertEquals(LocalDateTime.of(2026, 12, 22, 10, 0), saved.getCreatedAt());
    }

    @Test
    void detailsAreStoredWithTarget() {
        service.record(AuditActions.CATALOG_CHANGED, 1L, AuditTarget.brand(4L), AuditDetails.created("Togg"));

        AuditLog saved = saved();
        assertEquals(1L, saved.getActorUserId());
        assertEquals("brand", saved.getTargetType());
        assertEquals("4", saved.getTargetId());
        assertEquals(new AuditDetails("create", "Togg", null, null), saved.getDetails());
    }

    @Test
    void filterListContainsEveryAction() {
        Set<String> constants = Arrays.stream(AuditActions.class.getDeclaredFields())
                .filter(field -> Modifier.isPublic(field.getModifiers()) && field.getType() == String.class)
                .map(DatabaseAuditServiceTest::valueOf)
                .collect(Collectors.toSet());

        assertEquals(16, constants.size());
        assertEquals(constants, AuditActions.ALL);
    }

    private static String valueOf(Field constant) {
        try {
            return (String) constant.get(null);
        } catch (IllegalAccessException ex) {
            throw new IllegalStateException(ex);
        }
    }

    private AuditLog saved() {
        ArgumentCaptor<AuditLog> entry = ArgumentCaptor.forClass(AuditLog.class);
        verify(repository).save(entry.capture());
        return entry.getValue();
    }
}
