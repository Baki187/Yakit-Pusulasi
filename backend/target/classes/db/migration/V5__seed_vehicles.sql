-- ============================================================
-- Yakıt Maliyet Hesaplayıcı — Test Veri Seed Script'i
-- Türkiye pazarında yaygın 12 marka, ~20 model, ~38 trim
-- Tüketim değerleri gerçek dünya ortalamalarına yakın (referans amaçlı)
-- data_source = 'user' (manuel/seed veri anlamında kullanıldı)
-- ============================================================

-- ============================================================
-- 1. BRANDS
-- ============================================================
INSERT INTO brands (name, country, created_at) VALUES
('Renault',     'France',       NOW()),
('Volkswagen',  'Germany',      NOW()),
('Ford',        'USA',          NOW()),
('Fiat',        'Italy',        NOW()),
('Toyota',      'Japan',        NOW()),
('Hyundai',     'South Korea',  NOW()),
('Honda',       'Japan',        NOW()),
('Peugeot',     'France',       NOW()),
('Opel',        'Germany',      NOW()),
('Dacia',       'Romania',      NOW()),
('Skoda',       'Czech Republic', NOW()),
('Nissan',      'Japan',        NOW());

-- ============================================================
-- 2. MODELS
-- (brand_id'ler yukarıdaki INSERT sırasına göre 1-12 varsayılıyor)
-- ============================================================
INSERT INTO models (brand_id, name, start_year, end_year) VALUES
(1,  'Clio',        2019, NULL),  -- Renault
(1,  'Megane',      2020, NULL),
(2,  'Polo',        2018, NULL),  -- Volkswagen
(2,  'Golf',        2020, NULL),
(2,  'Passat',      2019, NULL),
(3,  'Fiesta',      2017, 2023),  -- Ford
(3,  'Focus',       2018, NULL),
(4,  'Egea',        2015, NULL),  -- Fiat
(5,  'Corolla',     2019, NULL),  -- Toyota
(5,  'C-HR',        2020, NULL),
(6,  'i20',         2020, NULL),  -- Hyundai
(6,  'Tucson',      2021, NULL),
(7,  'Civic',       2022, NULL),  -- Honda
(8,  '208',         2019, NULL),  -- Peugeot
(8,  '2008',        2020, NULL),
(9,  'Corsa',       2019, NULL),  -- Opel
(9,  'Astra',       2021, NULL),
(10, 'Sandero',     2020, NULL),  -- Dacia
(10, 'Duster',      2018, NULL),
(11, 'Octavia',     2020, NULL), -- Skoda
(12, 'Qashqai',     2021, NULL); -- Nissan

-- ============================================================
-- 3. TRIMS
-- consumption_city / consumption_highway = L/100km (elektrik için kWh/100km)
-- ============================================================

-- Renault Clio (model_id: 1)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(1, 'Clio 1.0 TCe Joy',        2023, 999,  65,  'petrol', 6.8, 4.9, NULL, 116, 'user', true),
(1, 'Clio 1.5 Blue dCi Icon',  2023, 1461, 85,  'diesel', 4.5, 3.6, NULL, 104, 'user', true),
(1, 'Clio 1.6 E-Tech Hybrid',  2023, 1598, 140, 'hev',    4.3, 4.0, NULL, 96,  'user', true);

-- Renault Megane (model_id: 2)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(2, 'Megane E-Tech EV60',      2023, NULL, 220, 'electric', 15.5, 17.0, 450, 0,   'user', true),
(2, 'Megane 1.3 TCe GT Line',  2022, 1332, 140, 'petrol',   7.2, 5.3, NULL, 128, 'user', true);

-- VW Polo (model_id: 3)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(3, 'Polo 1.0 TSI Life',       2023, 999,  95,  'petrol', 6.4, 4.6, NULL, 111, 'user', true),
(3, 'Polo 1.6 TDI Life',       2022, 1598, 95,  'diesel', 4.9, 3.9, NULL, 103, 'user', true);

-- VW Golf (model_id: 4)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(4, 'Golf 1.5 TSI Life',       2023, 1498, 130, 'petrol', 7.0, 5.1, NULL, 122, 'user', true),
(4, 'Golf 2.0 TDI Life',       2023, 1968, 116, 'diesel', 5.2, 4.1, NULL, 112, 'user', true),
(4, 'Golf GTE (PHEV)',         2022, 1395, 245, 'phev',   6.5, 5.5, 60,   28,  'user', true);

-- VW Passat (model_id: 5)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(5, 'Passat 1.5 TSI Business', 2023, 1498, 150, 'petrol', 7.5, 5.4, NULL, 132, 'user', true),
(5, 'Passat 2.0 TDI Business', 2023, 1968, 150, 'diesel', 5.6, 4.4, NULL, 118, 'user', true);

-- Ford Fiesta (model_id: 6)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(6, 'Fiesta 1.1 Ti-VCT Trend', 2021, 1084, 85,  'petrol', 7.1, 5.0, NULL, 119, 'user', true),
(6, 'Fiesta 1.5 TDCi Titanium',2021, 1499, 85,  'diesel', 4.7, 3.7, NULL, 106, 'user', true);

-- Ford Focus (model_id: 7)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(7, 'Focus 1.0 EcoBoost Trend', 2022, 999,  125, 'petrol', 7.3, 5.2, NULL, 124, 'user', true),
(7, 'Focus 1.5 EcoBlue Titanium',2022, 1499, 120, 'diesel', 5.0, 4.0, NULL, 113, 'user', true);

-- Fiat Egea (model_id: 8)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(8, 'Egea 1.4 Fire Easy',      2023, 1368, 95,  'petrol', 7.6, 5.5, NULL, 135, 'user', true),
(8, 'Egea 1.6 Multijet Lounge',2023, 1598, 130, 'diesel', 4.8, 3.8, NULL, 108, 'user', true),
(8, 'Egea 1.0 Firefly LPG',    2023, 999,  100, 'petrol', 6.9, 4.9, NULL, 118, 'user', true);

-- Toyota Corolla (model_id: 9)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(9, 'Corolla 1.5 Hybrid',      2023, 1490, 122, 'hev',    3.9, 3.6, NULL, 89,  'user', true),
(9, 'Corolla 1.6 Vision',      2022, 1598, 132, 'petrol', 6.7, 4.8, NULL, 117, 'user', true);

-- Toyota C-HR (model_id: 10)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(10, 'C-HR 1.8 Hybrid',        2023, 1798, 122, 'hev', 4.2, 3.9, NULL, 95, 'user', true);

-- Hyundai i20 (model_id: 11)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(11, 'i20 1.4 MPI Style',      2022, 1368, 100, 'petrol', 7.4, 5.3, NULL, 127, 'user', true),
(11, 'i20 1.4 CRDi Elite',     2021, 1396, 90,  'diesel', 4.6, 3.7, NULL, 105, 'user', true);

-- Hyundai Tucson (model_id: 12)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(12, 'Tucson 1.6 CRDi Elite',  2023, 1598, 136, 'diesel', 6.0, 4.7, NULL, 128, 'user', true),
(12, 'Tucson 1.6 T-GDi HEV',   2023, 1598, 230, 'hev',    5.8, 5.2, NULL, 132, 'user', true);

-- Honda Civic (model_id: 13)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(13, 'Civic 1.5 VTEC Turbo Elegance', 2023, 1498, 182, 'petrol', 7.8, 5.6, NULL, 138, 'user', true),
(13, 'Civic e:HEV Elegance',   2023, 1993, 184, 'hev', 4.5, 4.1, NULL, 103, 'user', true);

-- Peugeot 208 (model_id: 14)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(14, '208 1.2 PureTech Active', 2023, 1199, 100, 'petrol',  7.0, 5.0, NULL, 120, 'user', true),
(14, 'e-208 (Electric)',        2023, NULL, 136, 'electric', 16.0, 17.5, 340, 0,   'user', true);

-- Peugeot 2008 (model_id: 15)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(15, '2008 1.2 PureTech Allure', 2023, 1199, 130, 'petrol', 7.4, 5.4, NULL, 125, 'user', true),
(15, '2008 1.5 BlueHDi Allure',  2023, 1499, 130, 'diesel', 5.1, 4.1, NULL, 114, 'user', true);

-- Opel Corsa (model_id: 16)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(16, 'Corsa 1.2 Turbo Edition', 2023, 1199, 100, 'petrol', 6.9, 5.0, NULL, 118, 'user', true),
(16, 'Corsa-e (Electric)',      2023, NULL, 136, 'electric', 15.8, 17.2, 330, 0,   'user', true);

-- Opel Astra (model_id: 17)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(17, 'Astra 1.2 Turbo Edition', 2023, 1199, 130, 'petrol', 7.1, 5.2, NULL, 123, 'user', true),
(17, 'Astra 1.5 Diesel Edition',2023, 1499, 130, 'diesel', 5.0, 4.0, NULL, 112, 'user', true);

-- Dacia Sandero (model_id: 18)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(18, 'Sandero 1.0 TCe Comfort', 2023, 999, 90, 'petrol', 6.7, 4.8, NULL, 116, 'user', true),
(18, 'Sandero Stepway ECO-G (LPG)', 2023, 999, 100, 'petrol', 7.2, 5.2, NULL, 122, 'user', true);

-- Dacia Duster (model_id: 19)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(19, 'Duster 1.3 TCe Prestige', 2023, 1332, 130, 'petrol', 8.1, 5.9, NULL, 143, 'user', true),
(19, 'Duster 1.5 Blue dCi Prestige', 2023, 1461, 115, 'diesel', 5.4, 4.3, NULL, 122, 'user', true);

-- Skoda Octavia (model_id: 20)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(20, 'Octavia 1.5 TSI Ambition', 2023, 1498, 150, 'petrol', 7.2, 5.2, NULL, 126, 'user', true),
(20, 'Octavia 2.0 TDI Ambition', 2023, 1968, 150, 'diesel', 5.3, 4.2, NULL, 115, 'user', true);

-- Nissan Qashqai (model_id: 21)
INSERT INTO trims (model_id, trim_name, year, engine_displacement_cc, engine_power_hp, engine_fuel_type, consumption_city_l_100km, consumption_highway_l_100km, electric_range_km, co2_g_km, data_source, verified) VALUES
(21, 'Qashqai 1.3 DIG-T Tekna', 2023, 1332, 140, 'petrol', 7.8, 5.7, NULL, 133, 'user', true),
(21, 'Qashqai e-Power Tekna',   2023, 1497, 190, 'hev',    5.4, 5.0, NULL, 123, 'user', true);
