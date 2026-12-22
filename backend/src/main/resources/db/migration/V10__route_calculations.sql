-- V10: Hesaplama istatistikleri

-- Başarılı her hesaplama bir satırdır. Koordinat, adres veya etiket SAKLANMAZ.
-- Hesap veya donanım silinirse istatistik kalır, bağ kopar; misafir hesaplamasında user_id NULL'dır.
CREATE TABLE route_calculations (
    id            BIGSERIAL PRIMARY KEY,
    user_id       BIGINT REFERENCES users(id) ON DELETE SET NULL,
    trim_id       BIGINT REFERENCES trims(id) ON DELETE SET NULL,
    distance_km   NUMERIC(8,2) NOT NULL,
    fuel_cost_tl  NUMERIC(9,2) NOT NULL,
    toll_cost_tl  NUMERIC(9,2) NOT NULL DEFAULT 0,
    total_cost_tl NUMERIC(9,2) NOT NULL,
    round_trip    BOOLEAN NOT NULL DEFAULT FALSE,
    stop_count    SMALLINT NOT NULL DEFAULT 0,
    created_at    TIMESTAMP DEFAULT NOW(),
    CONSTRAINT chk_route_calc_nonnegative
        CHECK (distance_km >= 0 AND fuel_cost_tl >= 0 AND toll_cost_tl >= 0 AND total_cost_tl >= 0),
    CONSTRAINT chk_route_calc_stop_count
        CHECK (stop_count BETWEEN 0 AND 8)
);

-- Günlük hesaplama sayısı ve popüler araç istatistikleri için
CREATE INDEX idx_route_calculations_created_at ON route_calculations(created_at);
CREATE INDEX idx_route_calculations_trim_id ON route_calculations(trim_id);
