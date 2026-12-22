package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AuditLogDto;
import com.yolhesaplayici.dto.PageResponseDto;
import com.yolhesaplayici.entity.AuditLog;
import com.yolhesaplayici.entity.User;
import com.yolhesaplayici.exception.InvalidFieldException;
import com.yolhesaplayici.mapper.AuditLogMapper;
import com.yolhesaplayici.repository.AuditLogRepository;
import com.yolhesaplayici.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/** Denetim kaydının listelenmesi. Kayıt değiştirilemez ve silinemez. */
@Service
@RequiredArgsConstructor
public class AuditLogQueryService {

    private static final int MAX_PAGE_SIZE = 100;
    private static final Sort NEWEST_FIRST = Sort.by(Sort.Direction.DESC, "createdAt", "id");
    // Uç tarihler bu aralığa çekilir: veritabanının zaman damgası sınırı aşılmaz
    private static final LocalDate MIN_DATE = LocalDate.of(1970, 1, 1);
    private static final LocalDate MAX_DATE = LocalDate.of(9999, 12, 30);

    private final AuditLogRepository auditLogRepository;
    private final UserRepository userRepository;
    private final AuditLogMapper auditLogMapper;

    /** @param from ilk gün; null ise sınır yok. {@code to} son gündür ve dahildir. */
    @Transactional(readOnly = true)
    public PageResponseDto<AuditLogDto> list(String action, LocalDate from, LocalDate to, int page, int size) {
        String actionFilter = action == null ? "" : action.trim();
        if (!actionFilter.isEmpty() && !AuditActions.ALL.contains(actionFilter)) {
            throw new InvalidFieldException("action", "Bilinmeyen olay türü");
        }
        if (from != null && to != null && from.isAfter(to)) {
            throw new InvalidFieldException("from", "Başlangıç tarihi bitiş tarihinden sonra olamaz");
        }
        if (page < 0) {
            throw new IllegalArgumentException("Sayfa numarası negatif olamaz");
        }
        if (size < 1 || size > MAX_PAGE_SIZE) {
            throw new IllegalArgumentException("Sayfa boyutu 1-" + MAX_PAGE_SIZE + " arasında olmalıdır");
        }
        LocalDate firstDay = from == null ? MIN_DATE : clamp(from);
        LocalDate lastDay = to == null ? MAX_DATE : clamp(to);
        Page<AuditLog> logs = auditLogRepository.search(actionFilter, firstDay.atStartOfDay(),
                lastDay.plusDays(1).atStartOfDay(), PageRequest.of(page, size, NEWEST_FIRST));
        Map<Long, User> users = usersOf(logs.getContent());
        return PageResponseDto.of(logs.map(entry -> toDto(entry, users)));
    }

    private AuditLogDto toDto(AuditLog entry, Map<Long, User> users) {
        User actor = entry.getActorUserId() == null ? null : users.get(entry.getActorUserId());
        return auditLogMapper.toDto(entry, actor, targetName(entry, users));
    }

    private static String targetName(AuditLog entry, Map<Long, User> users) {
        if (AuditTarget.USER.equals(entry.getTargetType())) {
            User target = users.get(targetUserId(entry));
            return target == null ? null : target.getDisplayName();
        }
        return entry.getDetails() == null ? null : entry.getDetails().name();
    }

    /** Yapan ve hedef kullanıcılar satır satır değil, topluca okunur. */
    private Map<Long, User> usersOf(List<AuditLog> logs) {
        Set<Long> ids = logs.stream()
                .flatMap(entry -> Stream.of(entry.getActorUserId(), targetUserId(entry)).filter(Objects::nonNull))
                .collect(Collectors.toSet());
        return userRepository.findAllById(ids).stream().collect(Collectors.toMap(User::getId, Function.identity()));
    }

    private static Long targetUserId(AuditLog entry) {
        return AuditTarget.USER.equals(entry.getTargetType()) ? Long.valueOf(entry.getTargetId()) : null;
    }

    private static LocalDate clamp(LocalDate date) {
        if (date.isBefore(MIN_DATE)) {
            return MIN_DATE;
        }
        return date.isAfter(MAX_DATE) ? MAX_DATE : date;
    }
}
