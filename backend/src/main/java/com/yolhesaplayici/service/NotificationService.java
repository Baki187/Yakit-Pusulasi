package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.NotificationPreferenceDto;
import com.yolhesaplayici.dto.NotificationResponseDto;
import com.yolhesaplayici.dto.PageResponseDto;
import com.yolhesaplayici.dto.UnreadCountResponseDto;
import com.yolhesaplayici.entity.Notification;
import com.yolhesaplayici.entity.NotificationPreference;
import com.yolhesaplayici.exception.ResourceNotFoundException;
import com.yolhesaplayici.mapper.NotificationMapper;
import com.yolhesaplayici.repository.NotificationPreferenceRepository;
import com.yolhesaplayici.repository.NotificationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;

/** Kullanıcının kendi bildirimleri ve bildirim tercihi. */
@Service
@RequiredArgsConstructor
public class NotificationService {

    private static final int MAX_PAGE_SIZE = 100;
    private static final Sort NEWEST_FIRST = Sort.by(Sort.Direction.DESC, "createdAt", "id");

    private final NotificationRepository notificationRepository;
    private final NotificationPreferenceRepository preferenceRepository;
    private final NotificationMapper notificationMapper;

    @Transactional(readOnly = true)
    public PageResponseDto<NotificationResponseDto> list(Long userId, int page, int size) {
        if (page < 0) {
            throw new IllegalArgumentException("Sayfa numarası negatif olamaz");
        }
        if (size < 1 || size > MAX_PAGE_SIZE) {
            throw new IllegalArgumentException("Sayfa boyutu 1-" + MAX_PAGE_SIZE + " arasında olmalıdır");
        }
        return PageResponseDto.of(notificationRepository
                .findByUserId(userId, PageRequest.of(page, size, NEWEST_FIRST))
                .map(notificationMapper::toResponseDto));
    }

    @Transactional(readOnly = true)
    public UnreadCountResponseDto unreadCount(Long userId) {
        return new UnreadCountResponseDto(notificationRepository.countByUserIdAndIsReadFalse(userId));
    }

    /** Okunmuş bildirimde değişiklik yapmaz. */
    @Transactional
    public NotificationResponseDto markRead(Long userId, Long id) {
        Notification notification = findNotification(userId, id);
        if (!notification.getIsRead()) {
            notification.setIsRead(true);
            notification.setReadAt(LocalDateTime.now());
        }
        return notificationMapper.toResponseDto(notification);
    }

    @Transactional
    public void markAllRead(Long userId) {
        notificationRepository.markAllRead(userId, LocalDateTime.now());
    }

    @Transactional
    public void delete(Long userId, Long id) {
        notificationRepository.delete(findNotification(userId, id));
    }

    @Transactional(readOnly = true)
    public NotificationPreferenceDto getPreferences(Long userId) {
        return notificationMapper.toPreferenceDto(
                preferenceRepository.findById(userId).orElseGet(NotificationPreference::new));
    }

    @Transactional
    public NotificationPreferenceDto updatePreferences(Long userId, NotificationPreferenceDto request) {
        preferenceRepository.upsert(userId, request.fuelPriceAlerts(), LocalDateTime.now());
        return request;
    }

    /** Kayıt yoksa veya başkasınınsa aynı 404: kaydın varlığı sızmaz. */
    private Notification findNotification(Long userId, Long id) {
        return notificationRepository.findByIdAndUserId(id, userId)
                .orElseThrow(() -> new ResourceNotFoundException("Bildirim bulunamadı: " + id));
    }
}
