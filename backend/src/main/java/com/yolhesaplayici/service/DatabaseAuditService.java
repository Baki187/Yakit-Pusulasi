package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AuditDetails;
import com.yolhesaplayici.entity.AuditLog;
import com.yolhesaplayici.repository.AuditLogRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.LocalDateTime;

/**
 * Denetim kaydını veritabanına yazar. Çağıranın işlemine katılır: işlem geri alınırsa kayıt da geri alınır,
 * kayıt yazılamazsa işlem tamamlanmaz.
 */
@Service
@Transactional
@RequiredArgsConstructor
public class DatabaseAuditService implements AuditService {

    private final AuditLogRepository auditLogRepository;
    private final Clock clock;

    @Override
    public void record(String action, Long actorUserId, Long targetUserId) {
        record(action, actorUserId, targetUserId == null ? null : AuditTarget.user(targetUserId), null);
    }

    @Override
    public void record(String action, Long actorUserId, AuditTarget target, AuditDetails details) {
        AuditLog entry = new AuditLog();
        entry.setAction(action);
        entry.setActorUserId(actorUserId);
        if (target != null) {
            entry.setTargetType(target.type());
            entry.setTargetId(target.id());
        }
        entry.setDetails(details);
        entry.setCreatedAt(LocalDateTime.now(clock));
        auditLogRepository.save(entry);
    }
}
