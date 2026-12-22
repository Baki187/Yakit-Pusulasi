package com.yolhesaplayici.service;

import com.yolhesaplayici.dto.AuditDetails;

/** Güvenlik olaylarını ve yönetici işlemlerini denetim kaydına bildirir. Parola, token ve e-posta kayda verilmez. */
public interface AuditService {

    /**
     * Hedefi kullanıcı olan olay.
     *
     * @param action       {@link AuditActions} sabitlerinden biri
     * @param actorUserId  işlemi yapan kullanıcı; bilinmiyorsa null
     * @param targetUserId işlemden etkilenen kullanıcı; yoksa null
     */
    void record(String action, Long actorUserId, Long targetUserId);

    /**
     * @param target  işlemden etkilenen kayıt; yoksa null
     * @param details değişikliğin ayrıntısı; yoksa null
     */
    void record(String action, Long actorUserId, AuditTarget target, AuditDetails details);
}
