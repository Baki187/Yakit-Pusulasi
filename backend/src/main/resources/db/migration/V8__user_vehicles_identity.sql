-- V8: Araç kayıtlarını hesap kimliğine bağla

-- Mevcut satırlar anonim cihaz kimliğine (UUID) aittir. Anonim kimlik kalktığı için
-- bu kayıtların hangi hesaba ait olduğu bilinemez; hesaba taşınmaz, silinir.
DELETE FROM user_vehicles;
DELETE FROM vehicle_suggestions;

-- ---- user_vehicles ----
DROP INDEX idx_user_vehicles_user_id;
ALTER TABLE user_vehicles DROP COLUMN user_id;
ALTER TABLE user_vehicles ADD COLUMN user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE;
CREATE INDEX idx_user_vehicles_user_id ON user_vehicles(user_id);

UPDATE user_vehicles SET is_primary = FALSE WHERE is_primary IS NULL;
ALTER TABLE user_vehicles ALTER COLUMN is_primary SET DEFAULT FALSE;
ALTER TABLE user_vehicles ALTER COLUMN is_primary SET NOT NULL;

-- Kullanıcı başına en fazla bir ana araç
CREATE UNIQUE INDEX uq_user_vehicles_primary ON user_vehicles(user_id) WHERE is_primary;

-- ---- vehicle_suggestions ----
ALTER TABLE vehicle_suggestions DROP COLUMN user_id;
-- Hesap silinince öneri kalır, kişi bağı kopar
ALTER TABLE vehicle_suggestions ADD COLUMN user_id BIGINT REFERENCES users(id) ON DELETE SET NULL;
