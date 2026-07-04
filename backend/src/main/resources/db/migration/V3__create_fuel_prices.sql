-- V3: Yakıt Fiyatları

CREATE TABLE fuel_prices (
    id         SERIAL PRIMARY KEY,
    -- fuel_type: 'petrol' | 'diesel' | 'lpg' | 'electric'
    fuel_type  VARCHAR(20) NOT NULL UNIQUE,
    price_tl   NUMERIC(8,3) NOT NULL,
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Başlangıç seed verileri (Temmuz 2025 yaklaşık Türkiye fiyatları)
-- Gerçek fiyatlar için CollectAPI veya admin güncellemesi kullanılacak
INSERT INTO fuel_prices (fuel_type, price_tl) VALUES
    ('petrol',   42.00),
    ('diesel',   41.00),
    ('lpg',      18.50),
    ('electric',  5.50); -- kWh başına ₺
