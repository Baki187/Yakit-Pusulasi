package com.yolhesaplayici.service;

/** Güvenlik olaylarını denetim kaydına bildirir. Parola, token ve e-posta kayda verilmez. */
public interface AuditService {

    /**
     * @param action       olay adı, ör. {@code LOGIN}
     * @param actorUserId  işlemi yapan kullanıcı; bilinmiyorsa null
     * @param targetUserId işlemden etkilenen kullanıcı; yoksa null
     */
    void record(String action, Long actorUserId, Long targetUserId);
}
