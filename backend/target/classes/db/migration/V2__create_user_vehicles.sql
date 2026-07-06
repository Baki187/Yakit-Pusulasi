-- V2: Kullanıcı Araç Kayıtları

CREATE TABLE user_vehicles (
    id                BIGSERIAL PRIMARY KEY,
    -- user_id: flutter_secure_storage'dan gelen UUID (anonim kimlik)
    -- VARCHAR(100) → ileride Firebase Auth UID ile sorunsuz geçiş
    user_id           VARCHAR(100) NOT NULL,
    trim_id           BIGINT NOT NULL REFERENCES trims(id),
    nickname          VARCHAR(100),

    -- active_fuel_type: kullanıcının O AN kullandığı yakıt
    -- engine_fuel_type'dan farklı olabilir (örn. LPG dönüşümü)
    -- Değerler: 'diesel' | 'petrol' | 'lpg' | 'electric'
    active_fuel_type  VARCHAR(20) NOT NULL,

    -- custom_fuel_price: NULL ise API'dan gelen güncel fiyat kullanılır
    custom_fuel_price NUMERIC(8,2),

    -- is_primary: ana ekranda gösterilecek araç
    -- Bir userId için yalnızca bir kayıt true olabilir
    is_primary        BOOLEAN DEFAULT FALSE,

    created_at        TIMESTAMP DEFAULT NOW()
);

-- Hızlı kullanıcı sorguları için index
CREATE INDEX idx_user_vehicles_user_id ON user_vehicles(user_id);
