-- V15: Denetim kaydı ve uygulama ayarları

-- Güvenlik olayları ve yönetici işlemleri. Hesap silinirse kayıt kalır, yapan kullanıcı bağı kopar.
CREATE TABLE audit_logs (
    id            BIGSERIAL PRIMARY KEY,
    actor_user_id BIGINT REFERENCES users(id) ON DELETE SET NULL,
    action        VARCHAR(50) NOT NULL,
    target_type   VARCHAR(30),
    -- Kimlik, yakıt türü veya ayar anahtarı
    target_id     VARCHAR(50),
    -- Parola, token, e-posta, konum ve mesaj içeriği YAZILMAZ
    details       JSONB,
    created_at    TIMESTAMP DEFAULT NOW(),
    CONSTRAINT chk_audit_logs_target_type
        CHECK (target_type IN ('user', 'brand', 'model', 'trim', 'vehicle_suggestion', 'fuel_price',
                               'toll_point', 'toll_road', 'setting'))
);

CREATE INDEX idx_audit_logs_created_at ON audit_logs(created_at);
CREATE INDEX idx_audit_logs_actor ON audit_logs(actor_user_id);

-- Değerler tam sayıdır; varsayılan ve aralık uygulamada tanımlıdır (AppSettingKey)
CREATE TABLE app_settings (
    setting_key   VARCHAR(60) PRIMARY KEY,
    setting_value VARCHAR(200) NOT NULL,
    description   VARCHAR(200),
    updated_at    TIMESTAMP DEFAULT NOW(),
    updated_by    BIGINT REFERENCES users(id) ON DELETE SET NULL
);

INSERT INTO app_settings (setting_key, setting_value, description) VALUES
    ('max_vehicles_per_user',              '5',  'Bir kullanıcının ekleyebileceği en çok araç sayısı'),
    ('max_route_stops',                    '8',  'Bir rotadaki en çok ara durak sayısı'),
    ('fuel_price_max_age_days',            '7',  'Yakıt fiyatı bu kadar günden eskiyse güncel sayılmaz'),
    ('calculation_stats_retention_months', '12', 'Hesaplama istatistiklerinin saklandığı ay sayısı');
