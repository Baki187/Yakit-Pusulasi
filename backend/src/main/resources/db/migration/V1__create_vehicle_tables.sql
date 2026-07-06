-- V1: Araç Veritabanı — brands, models, trims

CREATE TABLE brands (
    id         BIGSERIAL PRIMARY KEY,
    name       VARCHAR(100) NOT NULL UNIQUE,
    country    VARCHAR(50),
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE models (
    id         BIGSERIAL PRIMARY KEY,
    brand_id   BIGINT NOT NULL REFERENCES brands(id) ON DELETE CASCADE,
    name       VARCHAR(150) NOT NULL,
    start_year INTEGER,
    end_year   INTEGER, -- NULL = hâlâ üretimde olma durumu 
    UNIQUE (brand_id, name)
);

CREATE TABLE trims (
    id                          BIGSERIAL PRIMARY KEY,
    model_id                    BIGINT NOT NULL REFERENCES models(id) ON DELETE CASCADE,
    trim_name                   VARCHAR(200),
    year                        INTEGER,

    -- Motor Bilgisi
    engine_displacement_cc      INTEGER,
    engine_power_hp             INTEGER,
    -- engine_fuel_type: fabrika çıkışı motor tipi (DEĞİŞMEZ)
    -- Değerler: 'diesel' | 'petrol' | 'electric' | 'phev' | 'hev'
    engine_fuel_type            VARCHAR(20) NOT NULL,

    -- Tüketim (L/100km — elektrik araçlar için kWh/100km)
    consumption_city_l_100km    NUMERIC(5,2),
    consumption_highway_l_100km NUMERIC(5,2),
    electric_range_km           INTEGER, -- BEV ve PHEV için

    -- Çevre & Kaynak
    co2_g_km                    INTEGER,
    -- data_source: 'eea' | 'carquery' | 'manual' | 'user'
    data_source                 VARCHAR(20) DEFAULT 'manual',
    verified                    BOOLEAN DEFAULT FALSE,

    created_at                  TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_trims_model_id ON trims(model_id);
CREATE INDEX idx_models_brand_id ON models(brand_id);
