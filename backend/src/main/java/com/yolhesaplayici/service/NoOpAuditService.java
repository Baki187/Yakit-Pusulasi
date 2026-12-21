package com.yolhesaplayici.service;

import org.springframework.stereotype.Service;

/** Yönetim modülü gelene kadar kullanılan boş uygulama; hiçbir şey yazmaz. */
@Service
public class NoOpAuditService implements AuditService {

    @Override
    public void record(String action, Long actorUserId, Long targetUserId) {
        // Bilerek boş: gerçek kayıt yönetim modülünde eklenecek
    }
}
