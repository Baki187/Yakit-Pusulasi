-- V14: Bildirimler

-- Uygulama içi bildirimler. Metin değil veri tutulur; metin istemcide, seçili dilde üretilir.
CREATE TABLE notifications (
    id         BIGSERIAL PRIMARY KEY,
    user_id    BIGINT      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    type       VARCHAR(30) NOT NULL,
    payload    JSONB       NOT NULL DEFAULT '{}',
    is_read    BOOLEAN     NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT NOW(),
    read_at    TIMESTAMP,
    CONSTRAINT chk_notifications_type
        CHECK (type IN ('fuel_price_change', 'suggestion_approved', 'suggestion_rejected'))
);

CREATE INDEX idx_notifications_user_read ON notifications(user_id, is_read);
CREATE INDEX idx_notifications_user_created ON notifications(user_id, created_at DESC);

-- Satır yalnızca kullanıcı tercihini değiştirince oluşur; satır yoksa varsayılanlar geçerlidir.
CREATE TABLE notification_preferences (
    user_id           BIGINT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    fuel_price_alerts BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at        TIMESTAMP DEFAULT NOW()
);
