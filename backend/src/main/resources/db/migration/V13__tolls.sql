-- V13: Geçiş ücretleri

-- Sabit ücretli geçişler (otomobil sınıfı). Rota çizgisi noktaya detection_radius_m kadar yaklaşırsa ücret eklenir.
CREATE TABLE toll_points (
    id                 BIGSERIAL PRIMARY KEY,
    name               VARCHAR(100) NOT NULL,
    type               VARCHAR(20)  NOT NULL,
    latitude           NUMERIC(9,6) NOT NULL,
    longitude          NUMERIC(9,6) NOT NULL,
    detection_radius_m INTEGER      NOT NULL DEFAULT 300,
    price_tl           NUMERIC(8,2) NOT NULL,
    tariff_date        DATE         NOT NULL,
    active             BOOLEAN      NOT NULL DEFAULT TRUE,
    updated_at         TIMESTAMP DEFAULT NOW(),
    -- Son güncelleyen yönetici; hesap silinirse tarife kalır, bağ kopar
    updated_by         BIGINT       REFERENCES users(id) ON DELETE SET NULL,
    CONSTRAINT uq_toll_points_name UNIQUE (name),
    CONSTRAINT chk_toll_points_type CHECK (type IN ('bridge', 'tunnel')),
    CONSTRAINT chk_toll_points_radius CHECK (detection_radius_m > 0),
    CONSTRAINT chk_toll_points_price CHECK (price_tl >= 0),
    CONSTRAINT chk_toll_points_position
        CHECK (latitude BETWEEN -90 AND 90 AND longitude BETWEEN -180 AND 180)
);

-- Ücretli otoyollar (otomobil sınıfı). Ücret, tam parkur ücretinin kullanılan mesafeye düşen payıdır.
CREATE TABLE toll_roads (
    id            BIGSERIAL PRIMARY KEY,
    name          VARCHAR(100) NOT NULL,
    -- Rota adımının yol kodu; birden fazlaysa virgülle
    road_ref      VARCHAR(30),
    -- Yol kodu yoksa adım adında aranır
    name_pattern  VARCHAR(100),
    -- Köprü hariç
    full_price_tl NUMERIC(8,2) NOT NULL,
    length_km     NUMERIC(6,1) NOT NULL,
    -- Aynı yol kodunu paylaşan hatları ve ücretsiz kesimleri ayıran sınır; NULL = sınırsız
    min_lat       NUMERIC(9,6),
    max_lat       NUMERIC(9,6),
    min_lng       NUMERIC(9,6),
    max_lng       NUMERIC(9,6),
    tariff_date   DATE         NOT NULL,
    active        BOOLEAN      NOT NULL DEFAULT TRUE,
    updated_at    TIMESTAMP DEFAULT NOW(),
    updated_by    BIGINT       REFERENCES users(id) ON DELETE SET NULL,
    CONSTRAINT uq_toll_roads_name UNIQUE (name),
    CONSTRAINT chk_toll_roads_match CHECK (road_ref IS NOT NULL OR name_pattern IS NOT NULL),
    CONSTRAINT chk_toll_roads_price CHECK (full_price_tl >= 0),
    CONSTRAINT chk_toll_roads_length CHECK (length_km >= 2),
    CONSTRAINT chk_toll_roads_area CHECK (min_lat < max_lat AND min_lng < max_lng)
);

-- Nokta, geçişin su üstündeki orta noktasıdır; kıyı yolları yarıçapa girmez.
INSERT INTO toll_points (name, type, latitude, longitude, detection_radius_m, price_tl, tariff_date) VALUES
    ('15 Temmuz Şehitler Köprüsü',  'bridge', 41.0455, 29.0343, 300,   59, '2026-01-01'),
    ('Fatih Sultan Mehmet Köprüsü', 'bridge', 41.0913, 29.0613, 300,   59, '2026-01-01'),
    ('Yavuz Sultan Selim Köprüsü',  'bridge', 41.2030, 29.1117, 300,  110, '2026-07-01'),
    ('Osmangazi Köprüsü',           'bridge', 40.7547, 29.5153, 300, 1170, '2026-07-01'),
    ('1915 Çanakkale Köprüsü',      'bridge', 40.3400, 26.6361, 300, 1170, '2026-07-01'),
    ('Avrasya Tüneli',              'tunnel', 41.0055, 28.9960, 300,  330, '2026-07-01');

-- Uzunluk ve sınırlar rota servisinin verisiyle ölçülmüştür. İki tarifeyi ayırmak dışında amacı olan sınırlar:
--   O-6 (27.10): Kınalı'daki bağlantı yolu da O-6 kodludur.
--   O-7 (enlem 41.10): İstanbul'daki Basın Ekspres Yolu da O-7 kodludur, ücretsizdir.
--   O-31 (27.80-27.85): aradaki Aydın Çevre Yolu iki tarifeye de girmez.
--   O-52 (35.75, 38.62): Adana-Yılankale gişesi arası ve Şanlıurfa Batı gişesinin doğusu ücretsizdir.
INSERT INTO toll_roads (name, road_ref, full_price_tl, length_km, min_lat, max_lat, min_lng, max_lng, tariff_date) VALUES
    ('Avrupa Otoyolu (Mahmutbey–Edirne)',         'O-3',        215, 216.2, NULL,  NULL,  NULL,  28.80, '2026-01-01'),
    ('Anadolu Otoyolu (Çamlıca–Akıncı)',          'O-4',        432, 390.6, NULL,  NULL,  29.08, 32.60, '2026-01-01'),
    ('Gebze–Orhangazi–İzmir Otoyolu',             'O-5',       1355, 404.7, NULL,  NULL,  NULL,  NULL,  '2026-07-01'),
    ('Malkara–Çanakkale Otoyolu',                 'O-6',        310,  80.1, NULL,  NULL,  NULL,  27.10, '2026-07-01'),
    ('Kuzey Marmara Otoyolu (Kınalı–Odayeri)',    'O-7',        260,  58.3, 41.10, NULL,  NULL,  28.84, '2026-07-01'),
    ('Kuzey Marmara Otoyolu (Odayeri–Kurnaköy)',  'O-7',        410,  65.6, NULL,  NULL,  28.84, 29.33, '2026-07-01'),
    ('Kuzey Marmara Otoyolu (Kurnaköy–Akyazı)',   'O-7',        600, 124.2, NULL,  NULL,  29.33, NULL,  '2026-07-01'),
    ('Ankara–Niğde Otoyolu',                      'O-21',       925, 294.5, 37.97, NULL,  NULL,  NULL,  '2026-07-01'),
    ('Niğde–Adana Otoyolu',                       'O-21,O-51',  226, 161.7, NULL,  37.97, NULL,  NULL,  '2026-01-01'),
    ('Adana–Gaziantep Otoyolu',                   'O-52',       130, 158.7, NULL,  NULL,  35.75, 37.35, '2026-01-01'),
    ('Gaziantep–Şanlıurfa Otoyolu',               'O-52',       130, 111.3, NULL,  NULL,  37.35, 38.62, '2026-01-01'),
    ('İzmir–Aydın Otoyolu',                       'O-31',        93,  87.5, NULL,  NULL,  NULL,  27.80, '2026-01-01'),
    ('Aydın–Denizli Otoyolu',                     'O-31',       590, 140.8, NULL,  NULL,  27.85, NULL,  '2026-07-01'),
    ('İzmir–Çeşme Otoyolu',                       'O-32',        68,  56.9, NULL,  NULL,  NULL,  26.90, '2026-01-01'),
    ('Menemen–Aliağa–Çandarlı Otoyolu',           'O-33',       240,  56.1, NULL,  NULL,  NULL,  NULL,  '2026-07-01');
