-- V9: Araç modülü kısıtları ve yeni sütunlar

-- ---- user_vehicles: kişisel tüketim ----
-- Fabrika tüketimine yüzde fark ya da doğrudan değer (L/100 km; elektrikli araçta kWh/100 km)
ALTER TABLE user_vehicles
    ADD COLUMN consumption_adjustment_percent     NUMERIC(5,2),
    ADD COLUMN custom_consumption_city_l_100km    NUMERIC(5,2),
    ADD COLUMN custom_consumption_highway_l_100km NUMERIC(5,2);

-- İzin verilen değerler ve sınırlar
ALTER TABLE user_vehicles
    ADD CONSTRAINT chk_user_vehicles_active_fuel
        CHECK (active_fuel_type IN ('diesel', 'petrol', 'lpg', 'electric')),
    ADD CONSTRAINT chk_user_vehicles_custom_price
        CHECK (custom_fuel_price > 0),
    ADD CONSTRAINT chk_user_vehicles_adjustment
        CHECK (consumption_adjustment_percent BETWEEN -50 AND 100),
    ADD CONSTRAINT chk_user_vehicles_custom_city
        CHECK (custom_consumption_city_l_100km > 0),
    ADD CONSTRAINT chk_user_vehicles_custom_highway
        CHECK (custom_consumption_highway_l_100km > 0);

-- Yüzde düzeltme ile doğrudan değer aynı anda dolu olamaz
ALTER TABLE user_vehicles
    ADD CONSTRAINT chk_user_vehicles_consumption_mode
        CHECK (consumption_adjustment_percent IS NULL
               OR (custom_consumption_city_l_100km IS NULL AND custom_consumption_highway_l_100km IS NULL));

-- ---- vehicle_suggestions: inceleme bilgisi ----
-- İnceleyen hesap veya oluşan donanım silinirse öneri kalır, bağ kopar
ALTER TABLE vehicle_suggestions
    ADD COLUMN reviewed_by      BIGINT REFERENCES users(id) ON DELETE SET NULL,
    ADD COLUMN approved_trim_id BIGINT REFERENCES trims(id) ON DELETE SET NULL;

-- Zorunlu alanlar ve izin verilen durumlar
ALTER TABLE vehicle_suggestions
    ALTER COLUMN brand_name SET NOT NULL,
    ALTER COLUMN model_name SET NOT NULL,
    ALTER COLUMN status SET NOT NULL,
    ADD CONSTRAINT chk_suggestions_status
        CHECK (status IN ('pending', 'approved', 'rejected'));

-- Kullanıcının kendi önerileri ve bekleyen öneri sınırı için
CREATE INDEX idx_suggestions_user_id ON vehicle_suggestions(user_id);

-- ---- trims: izin verilen yakıt türleri ve veri kaynakları ----
ALTER TABLE trims
    ADD CONSTRAINT chk_trims_engine_fuel
        CHECK (engine_fuel_type IN ('diesel', 'petrol', 'electric', 'phev', 'hev')),
    ADD CONSTRAINT chk_trims_data_source
        CHECK (data_source IN ('eea', 'carquery', 'manual', 'user'));
