-- V12: Kayıtlı rotalar ve yakıt defteri

-- Kullanıcının adıyla kaydettiği rota. Araç silinirse rota kalır, bağ kopar.
CREATE TABLE saved_routes (
    id                BIGSERIAL PRIMARY KEY,
    user_id           BIGINT       NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    user_vehicle_id   BIGINT       REFERENCES user_vehicles(id) ON DELETE SET NULL,
    name              VARCHAR(100) NOT NULL,
    origin_label      VARCHAR(200) NOT NULL,
    origin_lat        NUMERIC(9,6) NOT NULL,
    origin_lng        NUMERIC(9,6) NOT NULL,
    destination_label VARCHAR(200) NOT NULL,
    destination_lat   NUMERIC(9,6) NOT NULL,
    destination_lng   NUMERIC(9,6) NOT NULL,
    round_trip        BOOLEAN      NOT NULL DEFAULT FALSE,
    -- Aylık maliyet tahmini için; NULL ise tahmin yapılmaz
    days_per_week     SMALLINT,
    passenger_count   SMALLINT     NOT NULL DEFAULT 1,
    created_at        TIMESTAMP DEFAULT NOW(),
    updated_at        TIMESTAMP DEFAULT NOW(),
    -- Kayıt, düzenleme veya yeniden hesaplamada güncellenir; saklama süresi buradan işler
    last_used_at      TIMESTAMP    NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_saved_routes_user_name UNIQUE (user_id, name),
    CONSTRAINT chk_saved_routes_lat
        CHECK (origin_lat BETWEEN -90 AND 90 AND destination_lat BETWEEN -90 AND 90),
    CONSTRAINT chk_saved_routes_lng
        CHECK (origin_lng BETWEEN -180 AND 180 AND destination_lng BETWEEN -180 AND 180),
    CONSTRAINT chk_saved_routes_days
        CHECK (days_per_week BETWEEN 1 AND 7),
    CONSTRAINT chk_saved_routes_passengers
        CHECK (passenger_count BETWEEN 1 AND 9)
);

CREATE INDEX idx_saved_routes_user_id ON saved_routes(user_id);

-- Ara duraklar; sıra 1'den başlar
CREATE TABLE saved_route_stops (
    id             BIGSERIAL PRIMARY KEY,
    saved_route_id BIGINT       NOT NULL REFERENCES saved_routes(id) ON DELETE CASCADE,
    position       SMALLINT     NOT NULL,
    label          VARCHAR(200) NOT NULL,
    lat            NUMERIC(9,6) NOT NULL,
    lng            NUMERIC(9,6) NOT NULL,
    CONSTRAINT uq_saved_route_stops_position UNIQUE (saved_route_id, position),
    CONSTRAINT chk_saved_route_stops_position CHECK (position >= 1)
);

-- Yakıt alımları. Araç silinirse kayıtları da silinir.
CREATE TABLE fuel_logs (
    id              BIGSERIAL PRIMARY KEY,
    user_id         BIGINT       NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    user_vehicle_id BIGINT       NOT NULL REFERENCES user_vehicles(id) ON DELETE CASCADE,
    fueled_at       DATE         NOT NULL,
    fuel_type       VARCHAR(20)  NOT NULL,
    -- Elektrik için kWh
    liters          NUMERIC(7,2) NOT NULL,
    total_cost_tl   NUMERIC(9,2) NOT NULL,
    odometer_km     INTEGER      NOT NULL,
    -- Gerçek tüketim, ardışık "depo doldu" kayıtlarından hesaplanır
    is_full_tank    BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMP DEFAULT NOW(),
    CONSTRAINT chk_fuel_logs_type
        CHECK (fuel_type IN ('diesel', 'petrol', 'lpg', 'electric')),
    CONSTRAINT chk_fuel_logs_liters CHECK (liters > 0),
    CONSTRAINT chk_fuel_logs_cost CHECK (total_cost_tl >= 0),
    CONSTRAINT chk_fuel_logs_odometer CHECK (odometer_km >= 0)
);

CREATE INDEX idx_fuel_logs_vehicle_date ON fuel_logs(user_vehicle_id, fueled_at);
