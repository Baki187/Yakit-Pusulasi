# P02B — Backend Katalog Temeli (V1–V6, araç ve yakıt fiyatı tabloları, başlangıç verisi)

| Alan | Değer |
|---|---|
| ID | P02B |
| Modül | Altyapı (backend) |
| Bağımlılık | P02 |
| Girdi dokümanları | docs/04-database-design.md (Bölüm 3, 4.1, 4.2, 4.3), docs/modules/vehicle.md (Bölüm 5 kural 1–2), docs/modules/fuel.md (Bölüm 5 kural 1), docs/07-coding-standards.md, docs/prompts/ekler/V5__seed_vehicles.sql |
| Hedef | Araç kataloğu, kullanıcı aracı, yakıt fiyatı ve araç önerisi tabloları V1–V6 ile kurulur, başlangıç verisi yüklenir ve katalog ile yakıt fiyatı okuma uçları çalışır |

## 1. Amaç ve kapsam

Bu prompt, kimlik ve özellik modüllerinin üzerine kurulduğu ilk veritabanı katmanını oluşturur: altı migration,
bunların entity ve repository'leri, 12 marka, 21 model ve 44 donanımlık başlangıç kataloğu, dört yakıt fiyatı ve salt
okunur katalog ve fiyat uçları. P02'den sonra, P04'ten önce uygulanır.

**Bu prompt'ta yoktur:** kimlik ve yetki (P04; tüm uçların korunması orada yapılır), kullanıcı aracı, öneri ve
katalog yönetimi uçları (P04, P07), hesaplama ve adres (P09), fiyat güncelleme (P11). Tabloların sonraki
sürümlerde eklenen sütun ve kısıtları (`04` Bölüm 4.1–4.3'te görünen) kendi modüllerinin migration'larındadır.

Bu prompt hedef durumu tarif eder. Hedefin bir parçası zaten varsa yeniden yazma; kabul kriterini çalıştır,
uyuyorsa "zaten sağlanıyordu" yaz, uymuyorsa yalnızca farkı düzelt. `V1`–`V6` dosyaları projede varsa hiçbirine
dokunulmaz.

## 2. Girdi dokümanları

1. `docs/04-database-design.md` Bölüm 3, 4.1, 4.2, 4.3 (sütunların anlamı)
2. `docs/modules/vehicle.md` Bölüm 5 kural 1 ve 2; `docs/modules/fuel.md` Bölüm 5 kural 1
3. `docs/07-coding-standards.md` ve `docs/prompts/README.md`
4. `docs/prompts/ekler/V5__seed_vehicles.sql` (başlangıç kataloğu)
5. P02'nin ürettiği backend iskeleti

## 3. Kısıtlar

### 3.1 Sabit sürümler

| Öğe | Değer |
|---|---|
| Yeni bağımlılık | `org.mapstruct:mapstruct` ve `mapstruct-processor` 1.5.5.Final, `lombok-mapstruct-binding` 0.2.0 (yoksa); Lombok ve veritabanı bağımlılıkları P02'deki gibi |
| Migration klasörü | `backend/src/main/resources/db/migration` |
| Migration dosyaları | `V1__create_vehicle_tables.sql`, `V2__create_user_vehicles.sql`, `V3__create_fuel_prices.sql`, `V4__create_vehicle_suggestions.sql`, `V5__seed_vehicles.sql`, `V6__phev_electric_consumption.sql` |

### 3.2 YAPMA listesi

1. V5'in içeriğini yeniden yazma, sıralama veya düzeltme; ek dosyayı bayt düzeyinde aynen kopyala.
2. Bölüm 4'teki sütunlara ek sütun, kısıt veya indeks ekleme (sonraki migration'lar ekler).
3. Yazma ucu ekleme; bu prompt'ta yalnızca `GET` uçları vardır.
4. Entity'yi controller'dan döndürme; DTO kullan.
5. Birim testlerinde Spring bağlamı veya veritabanı kullanma.

## 4. Adımlar

1. **[AJAN] `V1__create_vehicle_tables.sql`**: tüm `id` sütunları `BIGSERIAL PRIMARY KEY`, tüm `created_at` sütunları `TIMESTAMP DEFAULT NOW()`.
   1.1. `brands`: `id`, `name VARCHAR(100) NOT NULL UNIQUE`, `country VARCHAR(50)`, `created_at`.
   1.2. `models`: `id`, `brand_id BIGINT NOT NULL REFERENCES brands(id) ON DELETE CASCADE`, `name VARCHAR(150) NOT NULL`, `start_year INTEGER`, `end_year INTEGER`, `UNIQUE (brand_id, name)`.
   1.3. `trims`: `id`, `model_id BIGINT NOT NULL REFERENCES models(id) ON DELETE CASCADE`, `trim_name VARCHAR(200)`, `year INTEGER`, `engine_displacement_cc INTEGER`, `engine_power_hp INTEGER`, `engine_fuel_type VARCHAR(20) NOT NULL`, `consumption_city_l_100km NUMERIC(5,2)`, `consumption_highway_l_100km NUMERIC(5,2)`, `electric_range_km INTEGER`, `co2_g_km INTEGER`, `data_source VARCHAR(20) DEFAULT 'manual'`, `verified BOOLEAN DEFAULT FALSE`, `created_at`.
   1.4. İndeksler: `idx_trims_model_id` (`trims.model_id`), `idx_models_brand_id` (`models.brand_id`).

2. **[AJAN] `V2__create_user_vehicles.sql`**: `user_vehicles`: `id`, `user_id VARCHAR(100) NOT NULL`, `trim_id BIGINT NOT NULL REFERENCES trims(id)`, `nickname VARCHAR(100)`, `active_fuel_type VARCHAR(20) NOT NULL`, `custom_fuel_price NUMERIC(8,2)`, `is_primary BOOLEAN DEFAULT FALSE`, `created_at`; indeks `idx_user_vehicles_user_id`. (`user_id` V8'de `users` tablosuna bağlanır.)

3. **[AJAN] `V3__create_fuel_prices.sql`**: `fuel_prices`: `id`, `fuel_type VARCHAR(20) NOT NULL UNIQUE`, `price_tl NUMERIC(8,3) NOT NULL`, `updated_at TIMESTAMP DEFAULT NOW()`; başlangıç satırları `petrol` 42.000, `diesel` 41.000, `lpg` 18.500, `electric` 5.500 (kWh başına).

4. **[AJAN] `V4__create_vehicle_suggestions.sql`**: `vehicle_suggestions`: `id`, `user_id VARCHAR(100)`, `brand_name VARCHAR(100)`, `model_name VARCHAR(150)`, `year INTEGER`, `engine_info TEXT`, `fuel_type VARCHAR(20)`, `consumption_data JSONB`, `status VARCHAR(20) DEFAULT 'pending'`, `admin_note TEXT`, `submitted_at TIMESTAMP DEFAULT NOW()`, `reviewed_at TIMESTAMP`; indeks `idx_suggestions_status`.

5. **[AJAN] `V5__seed_vehicles.sql`**: `docs/prompts/ekler/V5__seed_vehicles.sql` dosyasını aynı adla migration klasörüne kopyala.

6. **[AJAN] `V6__phev_electric_consumption.sql`**: `trims` tablosuna `consumption_electric_kwh_100km NUMERIC(5,2)`; `engine_fuel_type = 'phev'` ve `trim_name = 'Golf GTE (PHEV)'` olan satırda değer `17.00`. Yorum: PHEV donanımda şehir içi ve otoyol sütunları benzin tüketimidir, elektrik modu bu sütunu kullanır.

7. **[AJAN] Entity ve repository'ler**: `Brand`, `CarModel` (tablo `models`; `brand` ilişkisi), `Trim` (`model` ilişkisi), `UserVehicle` (`trim` ilişkisi), `FuelPrice`, `VehicleSuggestion` (`consumption_data` JSON eşlemesi); her biri için `JpaRepository`. Alan adları sütunların `camelCase` karşılığıdır. `ddl-auto=validate` geçmelidir.

8. **[AJAN] Servisler**: `VehicleService` (markalar ve modeller ada, donanımlar yıla azalan ve ada göre sıralı; olmayan marka, model veya donanımda `ResourceNotFoundException`), `FuelPriceService` (dört fiyat `petrol`, `diesel`, `lpg`, `electric` sırasıyla; olmayan türde `ResourceNotFoundException`), `FuelTypeValidator` (`vehicle.md` Bölüm 5 kural 2 eşleşmeleri; uymazsa `IllegalArgumentException`), `VehicleLimitExceededException` (P02'deki hata eşlemesinin kullandığı istisna).

9. **[AJAN] DTO, mapper ve uçlar**: `BrandResponseDto`, `CarModelResponseDto`, `TrimDetailResponseDto`, `FuelPriceResponseDto`; MapStruct `VehicleMapper`, `FuelPriceMapper`. `VehicleController`: `GET /api/vehicles/brands`, `/brands/{brandId}/models`, `/models/{modelId}/trims`, `/trims/{trimId}`. `FuelController`: `GET /api/fuel/prices`, `/api/fuel/prices/{type}`.

10. **[AJAN] Birim testleri**: `FuelTypeValidatorTest` (tüm izinli ve izinsiz eşleşmeler), `VehicleServiceTest` ve `FuelPriceServiceTest` (sıra, bulunamayan kayıt; Mockito).

11. **[AJAN] Doğrulama**: Bölüm 5'teki komutları sırayla çalıştır, gerçek çıktıyı rapora işle. DB parolasını kullanıcıdan iste; hiçbir dosyaya, loga veya rapora yazma.

## 5. Kabul kriterleri

| K | Bağlı adım | Komut | Beklenen |
|---|---|---|---|
| K1 | 1–9 | `backend/` içinde `mvn -q -DskipTests package` | Hatasız |
| K2 | 10 | Ortam değişkeni yokken `mvn test` | Başarısız 0 |
| K3 | 5 | `git diff --no-index docs/prompts/ekler/V5__seed_vehicles.sql backend/src/main/resources/db/migration/V5__seed_vehicles.sql` | Çıktı boş |
| K4 | 1–7 | Boş bir veritabanına karşı uygulamayı başlat | `Successfully applied 6 migrations` (sonraki prompt'lar da uygulanmışsa daha fazla); `Started BackendApplication` |
| K5 | 3–6 | `psql` ile `brands`, `models`, `trims`, `fuel_prices` satır sayıları | 12, 21, 44, 4 |
| K6 | 9 | `GET /api/vehicles/brands`, `GET /api/vehicles/brands/999999/models`, `GET /api/fuel/prices` | 200 ve 12 marka; 404 `RESOURCE_NOT_FOUND`; 200 ve 4 öğe |

K4–K6 için veritabanı veya parola yoksa "çalıştırılmadı" yaz.

## 6. Bitiş raporu

`docs/prompts/README.md` Bölüm 4 şablonuyla `docs/prompts/raporlar/P02B_rapor.md`. Ek: test sayısı; K5'teki satır sayıları; zaten sağlanan parçaların listesi.

## Sürüm notları

- v1 (2026-12-22): ilk yazım.
