-- V3: Yakıt Fiyatları

CREATE TABLE fuel_prices (
    id         BIGSERIAL PRIMARY KEY,
    -- fuel_type: 'petrol' | 'diesel' | 'lpg' | 'electric'
    fuel_type  VARCHAR(20) NOT NULL UNIQUE,
    price_tl   NUMERIC(8,3) NOT NULL,
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Başlangıç seed verileri (Temmuz 2025 yaklaşık Türkiye fiyatları)
-- Gerçek fiyatlar için CollectAPI veya admin güncellemesi kullanılacak
INSERT INTO fuel_prices (fuel_type, price_tl) VALUES
    ('petrol',   42.000),
    ('diesel',   41.000),
    ('lpg',      18.500),
    ('electric',  5.500); -- kWh başına ₺
