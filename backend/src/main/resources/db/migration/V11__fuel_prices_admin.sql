-- V11: Yakıt fiyatı yönetimi

-- Fiyatı son güncelleyen yönetici. Otomatik güncellemede NULL'dır; hesap silinirse fiyat kalır, bağ kopar.
ALTER TABLE fuel_prices
    ADD COLUMN updated_by BIGINT REFERENCES users(id) ON DELETE SET NULL;

-- Tarihi bilinmeyen fiyat eski sayılmaya devam eder
UPDATE fuel_prices SET updated_at = TIMESTAMP '1970-01-01 00:00:00' WHERE updated_at IS NULL;

ALTER TABLE fuel_prices
    ALTER COLUMN updated_at SET NOT NULL,
    ADD CONSTRAINT chk_fuel_prices_type
        CHECK (fuel_type IN ('petrol', 'diesel', 'lpg', 'electric')),
    ADD CONSTRAINT chk_fuel_prices_positive
        CHECK (price_tl > 0);
