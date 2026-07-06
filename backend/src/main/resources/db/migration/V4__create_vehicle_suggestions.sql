-- V4: Kullanıcı Araç Önerileri (admin onay akışı)

CREATE TABLE vehicle_suggestions (
    id               BIGSERIAL PRIMARY KEY,
    user_id          VARCHAR(100),
    brand_name       VARCHAR(100),
    model_name       VARCHAR(150),
    year             INTEGER,
    engine_info      TEXT,
    fuel_type        VARCHAR(20),
    consumption_data JSONB,
    -- status: 'pending' | 'approved' | 'rejected'
    status           VARCHAR(20) DEFAULT 'pending',
    admin_note       TEXT,
    submitted_at     TIMESTAMP DEFAULT NOW(),
    reviewed_at      TIMESTAMP
);

CREATE INDEX idx_suggestions_status ON vehicle_suggestions(status);
