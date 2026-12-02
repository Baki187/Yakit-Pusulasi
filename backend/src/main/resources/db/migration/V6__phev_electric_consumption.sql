-- V6: PHEV araçlar için ayrı elektrik tüketimi
-- PHEV trim'lerinde consumption_city/highway kolonları BENZİN tüketimini (L/100km) tutar.
-- Elektrik modunda kullanılacak tüketim bu yeni kolonda (kWh/100km) tutulur.
ALTER TABLE trims ADD COLUMN consumption_electric_kwh_100km NUMERIC(5,2);

-- Golf GTE (13 kWh batarya): yalnızca elektrikle sürüşte yaklaşık gerçek kullanım değeri
UPDATE trims
SET consumption_electric_kwh_100km = 17.00
WHERE engine_fuel_type = 'phev' AND trim_name = 'Golf GTE (PHEV)';
