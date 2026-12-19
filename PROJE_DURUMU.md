# Yakıt Pusulası — Proje Durum Raporu

| Alan                        | Değer                                                                      |
|-----------------------------|----------------------------------------------------------------------------|
| Rapor tarihi                | 06.12.2026                                                                 |
| Repo yolu                   | `C:\Users\bakia\OneDrive\Desktop\YolHesaplayici`                           |
| Aktif branch                | `main` (`origin/main` ile eşit; uzak depo: GitHub)                         |
| Son commit                  | `dde5bae` — "dökümanlara yazılanlar" — 02.12.2026 22:56 (toplam 24 commit) |
| Commit edilmemiş değişiklik | Rapor başlarken yoktu; şimdi yalnızca bu dosya yeni                        |

**Etiketler:** Yapıldı / Kısmen / Yapılmadı / DOĞRULANAMADI. `[D1]`–`[D8]` işaretleri Bölüm 12'deki maddelere gider.
**Yol kısaltmaları:** `BE/` = `backend/src/main/java/com/yolhesaplayici/`, `DB/` = `backend/src/main/resources/db/migration/`, `APP/` = `mobile_app/lib/`.

## 0. Tek Bakışta Özet

| Metrik                                                   | Değer                                                                                                   |
|----------------------------------------------------------|---------------------------------------------------------------------------------------------------------|
| Veritabanı tablo sayısı (Flyway ile oluşan)              | **6**                                                                                                   |
| REST endpoint sayısı                                     | **21** (11'ini mobil uygulama kullanıyor)                                                               |
| Flutter ekran sayısı                                     | **5**                                                                                                   |
| Kullanıcı rolü sayısı (backend'de gerçekten uygulanan)   | **0** (rol modeli yok; yalnızca paylaşılan bir admin anahtarı var)                                      |
| Gerçek kimlik doğrulama (kayıt/giriş/oturum) var mı      | **Hayır**                                                                                               |
| Backend internette barındırılıyor mu (deploy edilmiş mi) | **Hayır** (mobil yerel IP'ye bağlı, repoda deploy dosyası yok; repo dışı bir sunucu DOĞRULANAMADI [D1]) |
| Backend test sayısı / geçen                              | **13 / 13**                                                                                             |
| Flutter test sayısı / geçen                              | **1 / 1** (yer tutucu; hiçbir uygulama kodunu test etmiyor)                                             |
| Çalıştırılabilir durumda mı (Android)                    | **Hayır** — son commit'in temiz kopyasında `flutter build apk --debug` hata verdi (Bölüm 5.8)           |
| PDD `docs/` yapısı var mı                                | **Hayır**                                                                                               |

**En önemli üç tespit**
1. Son commit Android'de derlenmiyor: `receive_sharing_intent` eklentisinde JVM hedef uyuşmazlığı var. Eldeki tek APK 06.07.2026 tarihli ve güncel kodu içermiyor.
2. Admin ve kullanıcı filtreleri, URL'nin farklı yazılmasıyla atlatılabiliyor (izole bir sunucuda doğrulandı, Bölüm 4).
3. Ders hedeflerine uzaklık: 9 tablo, 10 ekran, kimlik/rol sisteminin tamamı, deploy ve PDD dokümanları eksik.

## 1. Genel Bilgi ve Teknoloji Yığını

### 1.1 Amaç
Yakıt Pusulası, Türkiye'deki sürücülere bir yolculuğun yakıt/enerji maliyetini hesaplar. Kullanıcı aracını seçer, haritadan varış noktasını belirler; sistem rotayı şehir içi/otoyol olarak ayırıp aracın tüketimi ve yakıt fiyatıyla maliyeti bulur. Benzin, dizel, LPG, elektrik, HEV ve PHEV desteklenir.

### 1.2 Klasör yapısı
```
YolHesaplayici/
├── backend/
│   ├── src/            (main: Java + migration'lar, test: 2 test sınıfı)
│   ├── target/         (derleme çıktısı, git dışı)
│   ├── pom.xml
│   └── reset_db.sql    (veritabanını elle sıfırlama betiği)
├── mobile_app/
│   ├── android/  ├── ios/  ├── lib/  ├── test/
│   ├── build/          (derleme çıktısı, git dışı)
│   ├── pubspec.yaml
│   └── README.md
├── düzeltilmesiGerekenler.md
├── en_son_yapilanlar.md
├── yeni_gereksinimler.md
└── Öneriler.md
```

### 1.3 Okunan dokümanlar

| Dosya                                                                  | Amacı                                                              |
|------------------------------------------------------------------------|--------------------------------------------------------------------|
| `yeni_gereksinimler.md`                                                | Eklenmesi düşünülen aday özelliklerin listesi (30 ayrıntılı madde) |
| `düzeltilmesiGerekenler.md`                                            | Bilinen açık sorunlar (5 backend/genel + 18 Flutter maddesi)       |
| `en_son_yapilanlar.md`                                                 | Geliştirme günlüğü (yalnızca 02.12.2026 kaydı)                     |
| `Öneriler.md`                                                          | Tema/palet ve tasarım önerileri                                    |
| `mobile_app/README.md`                                                 | Flutter'ın varsayılan şablonu; projeye özgü bilgi yok              |
| `mobile_app/ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md` | Flutter şablon dosyası                                             |

`docs/` klasörü ve kök `README.md` yok.

### 1.4 Backend (`backend/pom.xml`)

| Öğe         | Değer                                                 |
|-------------|-------------------------------------------------------|
| Java        | Hedef 17 (testler bu makinede JDK 25.0.2 ile çalıştı) |
| Spring Boot | 3.3.1                                                 |
| Build       | Maven (makinede 3.9.11; repoda `mvnw` yok)            |

| Bağımlılık                                          | Amaç                                       |
|-----------------------------------------------------|--------------------------------------------|
| spring-boot-starter-web                             | REST API                                   |
| spring-boot-starter-data-jpa                        | Veritabanı erişimi                         |
| spring-boot-starter-validation                      | İstek doğrulama                            |
| spring-boot-starter-cache + caffeine                | Adres arama önbelleği                      |
| spring-boot-starter-webflux                         | WebClient için eklenmiş; **kullanılmıyor** |
| postgresql, flyway-core, flyway-database-postgresql | Veritabanı ve migration                    |
| lombok 1.18.46, mapstruct 1.5.5.Final               | Kod üretimi, DTO dönüşümü                  |
| spring-boot-starter-test                            | JUnit + Mockito                            |

Spring Security ve JWT kütüphanesi **yok**.

### 1.5 Mobil (`mobile_app/pubspec.yaml`)
Flutter 3.32.2, Dart 3.8.1 (makinede kurulu); proje kısıtı SDK `>=3.4.0 <4.0.0`.

| Paket                             | Kilitli sürüm   | Amaç                        | Kullanılıyor mu              |
|-----------------------------------|-----------------|-----------------------------|------------------------------|
| dio                               | 5.10.0          | HTTP istemcisi              | Evet                         |
| flutter_riverpod                  | 2.6.1           | State management            | Evet                         |
| flutter_secure_storage            | 9.2.4           | Anonim UUID saklama         | Evet                         |
| uuid                              | 4.5.3           | UUID üretme                 | Evet                         |
| flutter_map                       | 7.0.2           | OSM haritası                | Evet                         |
| latlong2                          | 0.9.1           | Koordinat tipi              | Evet                         |
| geolocator                        | 13.0.4          | GPS                         | Evet                         |
| receive_sharing_intent            | 1.8.1           | Başka uygulamadan link alma | Evet (derlemeyi bozan paket) |
| geocoding                         | 3.0.0           | Adres ↔ koordinat           | **Hayır** (import yok)       |
| shared_preferences                | 2.5.3           | Tercih saklama              | **Hayır** (import yok)       |
| cupertino_icons                   | 1.0.8           | iOS ikonları                | **Hayır** (kullanım yok)     |
| flutter_test, flutter_lints 4.0.0 | —               | Test / lint (dev)           | Evet                         |

### 1.6 Veritabanı
PostgreSQL. Bu makinede 14 sürümünün kurulum klasörü var ve 5432 portu dinleniyor; canlı veritabanının sürümü ve içeriği DOĞRULANAMADI [D2].
Migration aracı Flyway: `enabled=true`, `baseline-on-migrate=true`, `clean-disabled=true`; Hibernate `ddl-auto=validate` (`backend/src/main/resources/application.properties`).

### 1.7 Dış servisler

| Servis              | Amaç                    | Sınıf                                      | API key               | Durum                                                     | Sınırlar                                       |
|---------------------|-------------------------|--------------------------------------------|-----------------------|-----------------------------------------------------------|------------------------------------------------|
| OSRM (genel sunucu) | Rota, mesafe            | `BE/service/OsrmService.java`              | Gerekmez              | Çalışıyor (HTTP 200)                                      | Demo sunucusu; kullanılabilirlik garantisi yok |
| Nominatim (OSM)     | Adres arama, ters arama | `BE/service/GeocodingService.java`         | Gerekmez              | Çalışıyor (HTTP 200)                                      | Saniyede 1 istek; istekler sırayla bekliyor    |
| CollectAPI          | Benzin/dizel/LPG fiyatı | `BE/service/FuelPriceService.java`         | Gerekir: **tanımsız** | Senkron atlanıyor; anahtarla çalıştığı DOĞRULANAMADI [D3] | Elektrik fiyatı vermiyor                       |
| Google kısa link    | Paylaşılan konumu çözme | `BE/service/GeocodingService.java`         | Gerekmez              | Ayrıştırma birim testli; canlı denenmedi                  | Yalnızca `goo.gl`, `maps.app.goo.gl`           |
| OSM karoları        | Harita görseli          | `APP/features/map/screens/map_screen.dart` | Gerekmez              | Kodda var                                                 | Zorunlu atıf yazısı eksik                      |

### 1.8 Ortam değişkenleri
Durum, bu makinenin Windows kullanıcı ve sistem düzeyindeki değişkenleridir; bir terminalde geçici tanımlananlar görülemez.

| Ad                        | Görevi                 | Durum    | Tanımsızsa                           |
|---------------------------|------------------------|----------|--------------------------------------|
| `DB_URL`                  | JDBC adresi            | Tanımsız | localhost varsayılanı                |
| `DB_USERNAME`             | Veritabanı kullanıcısı | Tanımsız | Koddaki varsayılan                   |
| `DB_PASSWORD`             | Veritabanı parolası    | Tanımsız | **Koda gömülü varsayılan**           |
| `PORT`                    | Sunucu portu           | Tanımsız | 8080                                 |
| `OSRM_URL`                | OSRM adresi            | Tanımsız | Etkisiz: kod bu ayarı hiç okumuyor   |
| `COLLECTAPI_KEY`          | Fiyat API anahtarı     | Tanımsız | Otomatik fiyat güncellemesi yapılmaz |
| `FUEL_PRICE_MAX_AGE_DAYS` | Fiyatın eskime süresi  | Tanımsız | 7 gün                                |
| `ADMIN_API_KEY`           | Admin anahtarı         | Tanımsız | Admin API 503 döner                  |
| `CORS_ORIGINS`            | İzinli origin          | Tanımsız | `*`                                  |

### 1.9 Çalıştırma adımları
Repoda yazılı kurulum rehberi yok; adımlar ayar dosyalarından çıkarıldı.

**Backend:** (1) PostgreSQL'de `yolhesaplayici` veritabanını oluştur. (2) `DB_PASSWORD` ve gerekiyorsa `ADMIN_API_KEY`, `COLLECTAPI_KEY` tanımla. (3) `backend/` içinde `mvn spring-boot:run`; Flyway tabloları kurar.
**Mobil:** (1) `APP/core/network/api_client.dart` içindeki IP'yi bilgisayarınkiyle değiştir. (2) `mobile_app/` içinde `flutter pub get`. (3) `flutter run` — **şu an Android derleme hatası veriyor** (Bölüm 5.8).

Backend bu inceleme sırasında çalışmıyordu ve başlatılmadı (açılışta veritabanına yazabilir); güncel şemayla açılışı DOĞRULANAMADI [D4].

### 1.10 Mobilin kullandığı backend adresi
`http://192.168.1.107:8080` — koda sabit yazılmış **yerel ağ IP'si** (`APP/core/network/api_client.dart:7`).
- Gerçek cihaz internet üzerinden backend'e **ulaşamaz**; yalnızca aynı Wi-Fi'da çalışır.
- Rapor anında bilgisayarın IP'si `192.168.1.106` idi; yani kodda yazan adres şu an **bu bilgisayara ait değil**.

## 2. Veritabanı

### 2.1 Migration'lar (`DB/`)

| Dosya                                | Ne yapıyor                                               |
|--------------------------------------|----------------------------------------------------------|
| `V1__create_vehicle_tables.sql`      | `brands`, `models`, `trims` tabloları ve 2 index         |
| `V2__create_user_vehicles.sql`       | `user_vehicles` tablosu ve 1 index                       |
| `V3__create_fuel_prices.sql`         | `fuel_prices` tablosu ve 4 başlangıç fiyatı              |
| `V4__create_vehicle_suggestions.sql` | `vehicle_suggestions` tablosu ve 1 index                 |
| `V5__seed_vehicles.sql`              | 12 marka, 21 model, 44 trim                              |
| `V6__phev_electric_consumption.sql`  | `trims`'e PHEV elektrik tüketimi kolonu; Golf GTE değeri |

### 2.2 Tablo listesi — toplam **6**
`brands`, `models`, `trims`, `user_vehicles`, `fuel_prices`, `vehicle_suggestions`. (Flyway'in `flyway_schema_history` tablosu sayılmadı.)

Aşağıdaki seed sayıları migration dosyalarından sayıldı.

#### 2.2.1 `brands` — araç markaları

| Kolon      | Tip          | Null     | Varsayılan   |
|------------|--------------|----------|--------------|
| id         | BIGSERIAL    | NOT NULL | otomatik     |
| name       | VARCHAR(100) | NOT NULL | —            |
| country    | VARCHAR(50)  | NULL     | —            |
| created_at | TIMESTAMP    | NULL     | NOW()        |

PK: `id` · FK: yok · Unique: `name` · Check: yok · Index: PK ve unique · Seed: **12**

#### 2.2.2 `models` — araç modelleri

| Kolon      | Tip          | Null            | Varsayılan  |
|------------|--------------|-----------------|-------------|
| id         | BIGSERIAL    | NOT NULL        | otomatik    |
| brand_id   | BIGINT       | NOT NULL        | —           |
| name       | VARCHAR(150) | NOT NULL        | —           |
| start_year | INTEGER      | NULL            | —           |
| end_year   | INTEGER      | NULL (üretimde) | —           |

PK: `id` · FK: `brand_id` → `brands(id)` ON DELETE CASCADE · Unique: `(brand_id, name)` · Check: yok · Index: `idx_models_brand_id` · Seed: **21**

#### 2.2.3 `trims` — motor/donanım ve tüketim

| Kolon                               | Tip          | Null     | Varsayılan   |
|-------------------------------------|--------------|----------|--------------|
| id                                  | BIGSERIAL    | NOT NULL | otomatik     |
| model_id                            | BIGINT       | NOT NULL | —            |
| trim_name                           | VARCHAR(200) | NULL     | —            |
| year                                | INTEGER      | NULL     | —            |
| engine_displacement_cc              | INTEGER      | NULL     | —            |
| engine_power_hp                     | INTEGER      | NULL     | —            |
| engine_fuel_type                    | VARCHAR(20)  | NOT NULL | —            |
| consumption_city_l_100km            | NUMERIC(5,2) | NULL     | —            |
| consumption_highway_l_100km         | NUMERIC(5,2) | NULL     | —            |
| electric_range_km                   | INTEGER      | NULL     | —            |
| co2_g_km                            | INTEGER      | NULL     | —            |
| data_source                         | VARCHAR(20)  | NULL     | 'manual'     |
| verified                            | BOOLEAN      | NULL     | FALSE        |
| created_at                          | TIMESTAMP    | NULL     | NOW()        |
| consumption_electric_kwh_100km (V6) | NUMERIC(5,2) | NULL     | —            |

PK: `id` · FK: `model_id` → `models(id)` ON DELETE CASCADE · Unique/Check: yok · Index: `idx_trims_model_id` · Seed: **44**

#### 2.2.4 `user_vehicles` — kullanıcının garajı

| Kolon             | Tip          | Null     | Varsayılan        |
|-------------------|--------------|----------|-------------------|
| id                | BIGSERIAL    | NOT NULL | otomatik          |
| user_id           | VARCHAR(100) | NOT NULL | — (cihaz UUID'si) |
| trim_id           | BIGINT       | NOT NULL | —                 |
| nickname          | VARCHAR(100) | NULL     | —                 |
| active_fuel_type  | VARCHAR(20)  | NOT NULL | —                 |
| custom_fuel_price | NUMERIC(8,2) | NULL     | —                 |
| is_primary        | BOOLEAN      | NULL     | FALSE             |
| created_at        | TIMESTAMP    | NULL     | NOW()             |

PK: `id` · FK: `trim_id` → `trims(id)` (silme kuralı yok: NO ACTION); `user_id` için FK **yok** · Unique/Check: yok · Index: `idx_user_vehicles_user_id` · Seed: 0

#### 2.2.5 `fuel_prices` — yakıt/elektrik fiyatı

| Kolon      | Tip          | Null     | Varsayılan  |
|------------|--------------|----------|-------------|
| id         | BIGSERIAL    | NOT NULL | otomatik    |
| fuel_type  | VARCHAR(20)  | NOT NULL | —           |
| price_tl   | NUMERIC(8,3) | NOT NULL | —           |
| updated_at | TIMESTAMP    | NULL     | NOW()       |

PK: `id` · FK: yok · Unique: `fuel_type` · Check: yok · Index: PK ve unique · Seed: **4**

#### 2.2.6 `vehicle_suggestions` — kullanıcı araç önerileri

| Kolon            | Tip          | Null     | Varsayılan   |
|------------------|--------------|----------|--------------|
| id               | BIGSERIAL    | NOT NULL | otomatik     |
| user_id          | VARCHAR(100) | NULL     | —            |
| brand_name       | VARCHAR(100) | NULL     | —            |
| model_name       | VARCHAR(150) | NULL     | —            |
| year             | INTEGER      | NULL     | —            |
| engine_info      | TEXT         | NULL     | —            |
| fuel_type        | VARCHAR(20)  | NULL     | —            |
| consumption_data | JSONB        | NULL     | —            |
| status           | VARCHAR(20)  | NULL     | 'pending'    |
| admin_note       | TEXT         | NULL     | —            |
| submitted_at     | TIMESTAMP    | NULL     | NOW()        |
| reviewed_at      | TIMESTAMP    | NULL     | —            |

PK: `id` · FK: yok · Unique/Check: yok · Index: `idx_suggestions_status` · Seed: 0

### 2.3 İlişkiler
- `brands` 1 — N `models`
- `models` 1 — N `trims`
- `trims` 1 — N `user_vehicles`
- `fuel_prices` ve `vehicle_suggestions` bağımsız (`vehicle_suggestions` marka/modeli metin olarak tutar).
- N — N ilişki yok; kullanıcı tablosu yok.

### 2.4 Entity – şema uyumu
6 entity (`BE/entity/`) 6 tabloyla birebir eşleşiyor; kod okumasıyla uyumsuzluk bulunmadı. `ddl-auto=validate` açılışta da kontrol eder (çalıştırılarak sınanmadı [D4]).

### 2.5 Sabit değer kümeleri
Hepsi düz metin; veritabanında ENUM veya CHECK yok.

| Alan | Geçerli değerler | Uygulamada doğrulanıyor mu |
|---|---|---|
| `trims.engine_fuel_type` | diesel, petrol, electric, phev, hev | Evet (`FuelTypeValidator`) |
| `user_vehicles.active_fuel_type` | diesel, petrol, lpg, electric | Evet |
| `fuel_prices.fuel_type` | petrol, diesel, lpg, electric | Dolaylı (yalnızca var olan satır güncellenir) |
| `vehicle_suggestions.status` | pending, approved, rejected | Serviste sabit atanıyor |
| `trims.data_source` | eea, carquery, manual, user | Hayır |

### 2.6 Veri bütünlüğü
- Tanımlı FK: **3**. Cascade: marka → model → trim. Garajda kullanılan bir trim silinemez (FK engeller).
- "Kullanıcı başına tek ana araç" ve "en fazla 5 araç" kuralları yalnızca serviste; veritabanı kısıtı yok.
- Fiyat ve tüketim için pozitif değer kontrolü veritabanında yok.

### 2.7 Seed verisi
12 marka, 21 model, 44 trim: 21 benzin, 13 dizel, 6 HEV, 3 elektrik, 1 PHEV. Kaynak: elle yazılmış yaklaşık değerler (`data_source='user'`, hepsi `verified=true`). Tüketim değerlerinin gerçeğe uygunluğu DOĞRULANAMADI [D5].

## 3. Backend — API ve İş Mantığı

### 3.1 Paket yapısı (`BE/`)

| Paket          | İçerik                                                                                 |
|----------------|----------------------------------------------------------------------------------------|
| controller (6) | Admin, Calculate, Fuel, Geocoding, UserVehicle, Vehicle                                |
| service (7)    | CalculationEngine, FuelPrice, FuelTypeValidator, Geocoding, Osrm, UserVehicle, Vehicle |
| repository (6) | Her entity için bir JPA repository                                                     |
| entity (6)     | Brand, CarModel, Trim, UserVehicle, FuelPrice, VehicleSuggestion                       |
| dto (15)       | İstek/yanıt sınıfları                                                                  |
| mapper (3)     | VehicleMapper, UserVehicleMapper (MapStruct), FuelPriceMapper (elle)                   |
| filter (3)     | AdminKeyFilter, UserIdFilter, FilterErrors                                             |
| config (3)     | CorsConfig, RestTemplateConfig, WebClientConfig                                        |
| exception (5)  | GlobalExceptionHandler + 4 özel exception                                              |

### 3.2 Endpoint tablosu — toplam **21**
"Mobil" sütunu, Flutter ekranlarının endpoint'i gerçekten çağırıp çağırmadığını gösterir.

| #   | Metot   | Yol                                                | Controller   | Amaç                  | Yetki                        | İstek                                                                                     | Yanıt                               | Hata kodları            | Mobil   |
|-----|---------|----------------------------------------------------|--------------|-----------------------|------------------------------|-------------------------------------------------------------------------------------------|-------------------------------------|-------------------------|---------|
| 1   | GET     | `/api/vehicles/brands`                             | Vehicle      | Markalar              | Yok                          | —                                                                                         | id, name, country                   | —                       | Evet    |
| 2   | GET     | `/api/vehicles/brands/{brandId}/models`            | Vehicle      | Modeller              | Yok                          | —                                                                                         | id, name, startYear, endYear        | 404                     | Evet    |
| 3   | GET     | `/api/vehicles/models/{modelId}/trims`             | Vehicle      | Trimler               | Yok                          | —                                                                                         | Trim detayı¹                        | 404                     | Evet    |
| 4   | GET     | `/api/vehicles/trims/{trimId}`                     | Vehicle      | Tek trim              | Yok                          | —                                                                                         | Trim detayı¹                        | 404                     | Hayır   |
| 5   | POST    | `/api/vehicles/suggestions`                        | Vehicle      | Araç önerisi          | Yok (X-User-ID isteğe bağlı) | brandName, modelName, year, engineInfo, fuelType, consumptionData                         | Öneri² (201)                        | —                       | Hayır   |
| 6   | GET     | `/api/users/{userId}/vehicles`                     | UserVehicle  | Garaj                 | X-User-ID                    | —                                                                                         | Araç³ listesi                       | 401, 403                | Evet    |
| 7   | POST    | `/api/users/{userId}/vehicles`                     | UserVehicle  | Araç ekle             | X-User-ID                    | trimId, nickname, activeFuelType, customFuelPrice                                         | Araç³ (201)                         | 400, 401, 403, 404, 409 | Evet    |
| 8   | PUT     | `/api/users/{userId}/vehicles/{vehicleId}`         | UserVehicle  | Araç güncelle         | X-User-ID                    | 7 ile aynı                                                                                | Araç³                               | 400, 401, 403, 404      | Hayır   |
| 9   | PATCH   | `/api/users/{userId}/vehicles/{vehicleId}/primary` | UserVehicle  | Ana araç yap          | X-User-ID                    | —                                                                                         | Araç³                               | 401, 403, 404           | Evet    |
| 10  | DELETE  | `/api/users/{userId}/vehicles/{vehicleId}`         | UserVehicle  | Araç sil              | X-User-ID                    | —                                                                                         | 204                                 | 401, 403, 404           | Evet    |
| 11  | GET     | `/api/fuel/prices`                                 | Fuel         | Tüm fiyatlar          | Yok                          | —                                                                                         | fuelType, priceTl, updatedAt, stale | —                       | Evet    |
| 12  | GET     | `/api/fuel/prices/{type}`                          | Fuel         | Tek fiyat             | Yok                          | —                                                                                         | 11 ile aynı                         | 404                     | Hayır   |
| 13  | POST    | `/api/calculate/route-cost`                        | Calculate    | Maliyet hesabı        | Yok                          | origin{lat,lon}, destination{lat,lon}, trimId, activeFuelType, customFuelPrice, roundTrip | Hesap sonucu⁴                       | 400, 404, 422, 503      | Evet    |
| 14  | GET     | `/api/geocode/search?q=`                           | Geocoding    | Adres arama           | Yok                          | q                                                                                         | lat, lon, displayName, type         | 400                     | Evet    |
| 15  | GET     | `/api/geocode/reverse?lat=&lon=`                   | Geocoding    | Koordinattan adres    | Yok                          | lat, lon                                                                                  | lat, lon, displayName               | 400                     | Hayır   |
| 16  | POST    | `/api/geocode/resolve-shared-link`                 | Geocoding    | Paylaşılan link çözme | Yok                          | url                                                                                       | lat, lon, label                     | 400, 404                | Evet    |
| 17  | GET     | `/api/admin/suggestions`                           | Admin        | Bekleyen öneriler     | X-Admin-Key                  | —                                                                                         | Öneri² listesi                      | 401, 503                | Hayır   |
| 18  | PUT     | `/api/admin/suggestions/{id}/approve`              | Admin        | Öneri onayla          | X-Admin-Key                  | adminNote                                                                                 | Öneri²                              | 401, 404, 503           | Hayır   |
| 19  | PUT     | `/api/admin/suggestions/{id}/reject`               | Admin        | Öneri reddet          | X-Admin-Key                  | adminNote                                                                                 | Öneri²                              | 401, 404, 503           | Hayır   |
| 20  | PUT     | `/api/admin/fuel/prices`                           | Admin        | Fiyat güncelle        | X-Admin-Key                  | [{fuelType, priceTl}]                                                                     | 11 ile aynı                         | 401, 503                | Hayır   |
| 21  | POST    | `/api/admin/fuel/prices/sync`                      | Admin        | CollectAPI senkronu   | X-Admin-Key                  | —                                                                                         | 11 ile aynı                         | 401, 503                | Hayır   |

¹ id, trimName, year, engineDisplacementCc, enginePowerHp, engineFuelType, consumptionCityL100km, consumptionHighwayL100km, electricRangeKm, consumptionElectricKwh100km
² id, userId, brandName, modelName, year, engineInfo, fuelType, consumptionData, status, adminNote, submittedAt, reviewedAt
³ id, userId, trim{id, trimName, year, engineFuelType, tüketimler, modelName, brandName}, nickname, activeFuelType, customFuelPrice, isPrimary, createdAt
⁴ outbound, returnLeg, combined, fuelPriceUsed, fuelPriceSource, fuelPriceUpdatedAt, fuelPriceStale, petrolPriceUsed. outbound/returnLeg: totalDistanceKm, cityKm, highwayKm, estimatedFuelL, electricKwh, petrolL, totalCostTL, segments, routeGeometry

### 3.3 Filtreler ve güvenlik katmanı

| Filtre                          | Kapsam                                                                   | Davranış                                            | Kodlar                                 |
|---------------------------------|--------------------------------------------------------------------------|-----------------------------------------------------|----------------------------------------|
| `BE/filter/AdminKeyFilter.java` | `/api/admin` ile başlayan yollar                                         | `X-Admin-Key` başlığını sabit zamanlı karşılaştırır | 401 yanlış/eksik, 503 anahtar tanımsız |
| `BE/filter/UserIdFilter.java`   | Başlığı tüm isteklerde okur; `/api/users/{userId}` altında zorunlu tutar | `X-User-ID` ile yoldaki `userId` aynı olmalı        | 401 eksik, 403 farklı                  |

- Spring Security yok.
- **Zafiyet:** İki filtre de ham (çözümlenmemiş) istek URI'sine bakıyor, Spring ise yolu çözümleyerek eşliyor. Bu yüzden yolun farklı biçimde yazılmasıyla filtreler atlanabiliyor (kanıt Bölüm 4).
- **CORS** (`BE/config/CorsConfig.java`): `/api/**` için varsayılan `*`, credentials kapalı. Değer tek öğe sayıldığından virgüllü liste çalışmaz.
- İstek sınırı (rate limit) yok.

### 3.4 Hata yönetimi
- `BE/exception/GlobalExceptionHandler.java`: `VehicleLimitExceededException` → 409, `ResourceNotFoundException` → 404, `IllegalArgumentException` → 400.
- `BE/controller/CalculateController.java`: `RouteNotFoundException` → 422, `OsrmServiceException` → 503 (JSON değil düz metin).
- Hesap motoru `ResponseStatusException` kullanıyor. Spring Boot varsayılanı bu mesajları yanıta koymadığı için Türkçe açıklamalar istemciye ulaşmaz.
- Doğrulama hataları için özel handler yok.

### 3.5 Servis iş kuralları

| Servis                            | Kurallar                                                                                                                                                        |
|-----------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `FuelTypeValidator`               | dizel→dizel; benzin→benzin/LPG; elektrik→elektrik; PHEV→benzin/elektrik; HEV→benzin                                                                             |
| `UserVehicleService`              | En fazla 5 araç (409); ilk araç otomatik ana araç; ana araç silinince en eski kalan araç ana olur; sahiplik kontrolü                                            |
| `CalculationEngineService`        | Şehir km × şehir tüketimi + otoyol km × otoyol tüketimi; LPG için %20 fazla tüketim; gidiş-dönüşte dönüş rotası ayrıca sorgulanır; HEV benzinli gibi hesaplanır |
| `CalculationEngineService` (PHEV) | Elektrik modunda menzile kadar kWh, kalanı benzin; dönüşte şarj yok varsayılır; veri yoksa 422                                                                  |
| `OsrmService`                     | Adım "otoyol" sayılır: ad/ref otoyol ifadesi içeriyorsa veya ortalama hız ≥ 80 km/s ise; diğerleri şehir içi                                                    |
| `FuelPriceService`                | 7 gün veya daha eski fiyat `stale`; CollectAPI'de Opet/Petrol Ofisi öncelikli; elektrik yalnızca admin ile güncellenir                                          |
| `GeocodingService`                | Nominatim'e saniyede 1 istek; Google Maps linkinden koordinat (3 desen) veya yer adı çıkarma; kısa linkte izinli host listesi                                   |
| `VehicleService`                  | Katalog okuma; öneri kaydetme/onaylama/reddetme. Onay yalnızca `status` değiştirir, **kataloğa araç eklemez**                                                   |

### 3.6 Zamanlanmış görevler

| Görev                                 | Zaman                        | Dosya                                 |
|---------------------------------------|------------------------------|---------------------------------------|
| Fiyat senkronu                        | Her gün 08:00 (`@Scheduled`) | `BE/service/FuelPriceService.java:69` |
| Açılış senkronu ve eski fiyat uyarısı | Uygulama hazır olunca        | `BE/service/FuelPriceService.java:48` |

`COLLECTAPI_KEY` tanımsız olduğundan ikisi de fiyatı değiştirmeden döner.

### 3.7 Önbellek
Caffeine: `geocodeSearch` ve `geocodeReverse`; en fazla 5000 kayıt, 24 saat; boş sonuç saklanmaz. `resolveSharedLink` içindeki çağrılar aynı sınıftan yapıldığı için önbelleğe uğramaz.

## 4. Kimlik Doğrulama ve Yetkilendirme

| Soru                                             | Cevap      | Kanıt                                                                                                       |
|--------------------------------------------------|------------|-------------------------------------------------------------------------------------------------------------|
| Kayıt endpoint'i ve ekranı var mı?               | **Hayır**  | Endpoint tablosunda (3.2) ve ekranlarda (5.2) yok                                                           |
| Giriş/çıkış var mı? Token üretiliyor mu?         | **Hayır**  | `pom.xml`'de Spring Security/JWT yok                                                                        |
| Oturum yönetimi?                                 | **Hayır**  | Süre, yenileme, iptal yok; süresiz bir UUID güvenli depoda (`APP/core/services/user_identity_service.dart`) |
| Şifre hash'leniyor mu? Kullanıcı tablosu var mı? | **Hayır**  | Şifre ve `users` tablosu yok (2.2)                                                                          |
| Rol kavramı var mı? Rol–yetki eşlemesi nerede?   | **Hayır**  | Rol tablosu/enum'u yok                                                                                      |
| Yetkilendirme backend'de mi?                     | **Kısmen** | `AdminKeyFilter` ve `UserIdFilter` backend'de; atlatılabiliyor                                              |
| Admin işlemleri nasıl korunuyor?                 | **Kısmen** | Tek paylaşılan anahtar; kişi bazlı admin yok                                                                |
| Mobilde korumalı ekran/rota var mı?              | **Hayır**  | `APP/app.dart` doğrudan haritayı açıyor                                                                     |

**Mevcut kimlik mekanizması:** İlk açılışta rastgele UUID üretilir ve her istekte `X-User-ID` başlığıyla gönderilir. Zayıf yönleri:
- UUID aynı anda hem kimlik hem "şifre"; sunucu doğrulamaz, isteyen istediği değeri gönderebilir.
- Şifrelenmemiş HTTP ve URL yolu üzerinden gidiyor; ağda ve loglarda görülebilir.
- Çalınırsa iptal edilemez; uygulama verisi silinirse garaj kaybolur; cihazlar arası geçiş yok.

**Filtre atlatma testi:** Projenin derlenmiş filtre sınıfları, proje dışındaki geçici bir klasörde gömülü Tomcat ve sahte controller ile çalıştırıldı (veritabanı yok). Normal yol 401 döndü; aynı yolun farklı yazılmış biçimleri kimlik bilgisi olmadan 200 döndü: `/api/admin` için 2 biçim, `/api/users` için 1 biçim. Atlatma, anahtar tanımsızken beklenen 503'ü de etkisiz bırakır (aynı kontrol noktası).

### Mevcut durum ile ders gereksinimi arasındaki fark
1. Kullanıcı tablosu, kayıt, giriş, çıkış ve oturum tamamen eksik.
2. Rol modeli yok; ders en az 2-3 rol istiyor.
3. İşlem bazlı (C/R/U/D) yetki yok; yalnızca "kendi yolun mu" ve "anahtar doğru mu" kontrolü var.
4. Mobilde role göre menü/ekran ve korumalı rota yok; admin ekranı yok.
5. Backend kontrolü var ama güvenilir değil (doğrulanmayan kimlik + atlatılabilen filtre).

## 5. Mobil Uygulama (Flutter)

### 5.1 Yapı ve mimari (15 Dart dosyası)
```
lib/
├── main.dart, app.dart
├── core/
│   ├── models/models.dart
│   ├── network/api_client.dart
│   ├── providers/providers.dart
│   ├── repositories/repositories.dart
│   ├── services/geocoding_service.dart, user_identity_service.dart
│   └── theme/app_theme.dart
└── features/
    ├── fuel/screens/fuel_price_screen.dart, route_result_screen.dart
    ├── map/screens/map_screen.dart
    ├── map/widgets/address_search_bar.dart
    └── vehicle/screens/my_vehicles_screen.dart, vehicle_selection_screen.dart
```
Özellik bazlı klasörleme; state Riverpod (Provider / FutureProvider / StateProvider); veri erişimi repository katmanında; routing `Navigator.push` + `MaterialPageRoute` (isimli rota veya go_router yok).

### 5.2 Ekranlar — toplam **5**
İsimli rota olmadığından sınıf adı verildi. Alt paneller ve sihirbaz adımları ayrı ekran sayılmadı.

| #  | Dosya (`APP/features/`)                         | Sınıf                  | Amaç                              | Endpoint (3.2 no)    | Loading                 | Error                                            | Empty                              | Responsive önlem                             |
|----|-------------------------------------------------|------------------------|-----------------------------------|----------------------|-------------------------|--------------------------------------------------|------------------------------------|----------------------------------------------|
| 1  | `map/screens/map_screen.dart`                   | MapScreen              | Harita, adres arama, varış seçimi | 14, 16               | Evet                    | Kısmen: GPS ve arama hataları sessiz             | Hayır: sonuçsuz aramada mesaj yok  | Kısmen: üstte SafeArea; alt panelde yok      |
| 2  | `vehicle/screens/my_vehicles_screen.dart`       | MyVehiclesScreen       | Garaj: seç, sil, ana yap          | 6, 9, 10             | Evet                    | Kısmen: liste hatası var, sil/ana yap hatası yok | Evet                               | Kısmen: liste kayar; uzun araç adı taşabilir |
| 3  | `vehicle/screens/vehicle_selection_screen.dart` | VehicleSelectionScreen | 4 adımlı araç ekleme              | 1, 2, 3, 7           | Kısmen: kaydederken yok | Evet: ham hata metni                             | Hayır                              | Kısmen: son adım kaydırılamıyor              |
| 4  | `fuel/screens/fuel_price_screen.dart`           | FuelPriceScreen        | Fiyat onayı ve hesaplama          | 11, 13               | Evet                    | Evet: ham hata metni                             | Evet: "sistemde fiyat yok"         | Hayır: kaydırılamıyor, klavyede taşma riski  |
| 5  | `fuel/screens/route_result_screen.dart`         | RouteResultScreen      | Maliyet ve rota sonucu            | — (veri 4. ekrandan) | Gerekmez                | Gerekmez                                         | Kısmen: rota yoksa harita gizlenir | Kısmen: kayar; sekme yüksekliği sabit 280    |

`MediaQuery`, `LayoutBuilder` veya `OrientationBuilder` hiçbir yerde kullanılmıyor.

### 5.3 Navigasyon akışı
- MapScreen (açılış)
  - Araç ikonu → MyVehiclesScreen
    - Araca dokun → seçilir, MapScreen'e döner
    - Araç Ekle → VehicleSelectionScreen (marka → model → trim → yakıt/kaydet) → yeni MyVehiclesScreen
  - Hesapla (konum + varış + seçili araç gerekir) → FuelPriceScreen → RouteResultScreen
  - Başka uygulamadan link paylaşımı → alt panel: başlangıç veya hedef

### 5.4 API katmanı
Tek Dio istemcisi (`APP/core/network/api_client.dart`): sabit base URL, bağlantı 10 sn, yanıt 15 sn, her istekte `X-User-ID`. Global hata yönetimi yok (TODO). `geocoding_service.dart` tüm hataları yutup boş sonuç döner. Gidiş-dönüşte backend iki OSRM çağrısı yaptığından (her biri okuma için 8 sn'ye kadar) mobil 15 sn sınırı aşılabilir.

### 5.5 Modeller — 11 sınıf
`APP/core/models/models.dart` (10): Brand, CarModel, Trim, UserVehicle, FuelPrice, RouteCostRequest, OsrmSegment, RouteLegCost, CombinedCost, RouteCostResponse. `APP/core/services/geocoding_service.dart` (1): GeocodingResult.

### 5.6 Cihaz özellikleri
Hiçbiri bu incelemede cihazda çalıştırılmadı; çalışma durumu DOĞRULANAMADI [D6].

| Özellik | Kodda | Not |
|---|---|---|
| GPS | Yapıldı | Kalıcı ret veya kapalı GPS'te kullanıcıya mesaj yok |
| Harita (flutter_map + OSM) | Yapıldı | OSM atfı eksik |
| Paylaşım alma (share intent) | Yapıldı (Android) | Derleme hatasının kaynağı olan paket |
| Güvenli depolama | Yapıldı | Anonim UUID için |

### 5.7 Android / iOS / diğer

| Öğe | Değer |
|---|---|
| minSdk / targetSdk / compileSdk | 21 / 35 / 35 (Flutter 3.32.2 varsayılanı) |
| ndkVersion | 27.0.12077973 |
| Gradle / AGP / Kotlin | 8.12 / 8.7.3 / 2.1.0 |
| İzinler | INTERNET, ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION. **Arka plan konumu istenmiyor** |
| intent-filter | MAIN/LAUNCHER; SEND `text/plain` |
| Cleartext HTTP | Açık (`usesCleartextTraffic=true`) |
| Release imzası | Debug anahtarı (`mobile_app/android/app/build.gradle.kts`) |
| iOS | Şablon proje; `Info.plist`'te konum izni açıklaması yok, görünen ad "Mobile App". Çalışması DOĞRULANAMADI [D7] |
| Tema | Yalnızca koyu; ekranlarda çok sayıda sabit renk |
| Çoklu dil (l10n) | Yapılmadı (metinler Türkçe sabit) |
| Yerel bildirim / push | Yapılmadı |

### 5.8 Android derleme kanıtı

| Kontrol | Sonuç |
|---|---|
| `flutter build apk --debug`, son commit'in proje dışındaki temiz kopyasında (JDK 17) | **BAŞARISIZ**: `:receive_sharing_intent:compileDebugKotlin` — "Inconsistent JVM-target compatibility … (1.8) and … (17)" |
| Eldeki APK | `mobile_app/build/app/outputs/flutter-apk/app-debug.apk`, 06.07.2026 13:56 |
| APK güncel mi | **Hayır**: `receive_sharing_intent` 08.07.2026'da eklendi; APK'nın manifestinde SEND filtresi yok |
| Gerçek cihazda çalışma | 06.07.2026 tarihli `23e7e05` commit mesajı "telefon bağlantısı sağlandı" diyor; güncel sürüm için kanıt yok |

## 6. Test ve Kalite

### 6.1 Backend (`mvn -o -q test`, 06.12.2026)

| Test sınıfı | Test | Geçen | Kalan |
|---|---|---|---|
| `CalculationEngineServiceTest` | 6 | 6 | 0 |
| `GeocodingLinkParsingTest` | 7 | 7 | 0 |
| **Toplam** | **13** | **13** | **0** |

### 6.2 Flutter
- `flutter analyze --no-pub`: **0 hata, 0 uyarı, 20 bilgi**.
- `flutter test --no-pub`: **1 / 1** geçti; `mobile_app/test/widget_test.dart` yalnızca `expect(true, isTrue)`.

En önemli 5 analyze bulgusu:
1. `withOpacity` deprecated — toplam 10 yer (5'i `route_result_screen.dart`, 5'i `my_vehicles_screen.dart`).
2. `prefer_const_constructors` — `map_screen.dart` (6) ve `my_vehicles_screen.dart` (1).
3. `prefer_const_literals_to_create_immutables` — `map_screen.dart:317` ve `:355`.
4. `prefer_const_declarations` — `route_result_screen.dart:19`.
5. Analyze, Gradle derleme hatasını **göstermez**; temiz sonuç "derleniyor" anlamına gelmez.

### 6.3 Kapsam

| Alan | Durum |
|---|---|
| Hesap motoru: benzin, PHEV | Test edilmiş |
| Google Maps link ayrıştırma, kısa link güvenliği | Test edilmiş |
| LPG, HEV, dizel, tam elektrik, özel fiyat hesabı | Test edilmemiş |
| Filtreler (admin/kullanıcı) | Test edilmemiş |
| OSRM segment ayrımı | Test edilmemiş |
| Controller, repository, migration (entegrasyon) | Test edilmemiş |
| Garaj kuralları (5 araç, ana araç) | Test edilmemiş |
| Flutter ekranları | Test edilmemiş |

### 6.4 TODO / FIXME / HACK
Toplam 3 TODO; FIXME ve HACK yok.

| Yer | Not |
|---|---|
| `mobile_app/lib/core/network/api_client.dart:36` | Global hata yönetimi |
| `mobile_app/android/app/build.gradle.kts:23` | Application ID (şablon) |
| `mobile_app/android/app/build.gradle.kts:35` | Release imzası (şablon) |

## 7. Özellik Durum Tablosu

### 7.1 `yeni_gereksinimler.md` — 30 ayrıntılı madde
Sonuç: **0 Yapıldı, 3 Kısmen, 27 Yapılmadı.**

| Madde no | Özellik | Durum | Kanıt | Not |
|---|---|---|---|---|
| 0.1 | Kullanıcı hesabı ve giriş | Yapılmadı | kodda yok | Ders için zorunlu |
| 0.2 | Push bildirim | Yapılmadı | kodda yok | |
| 1.1 | Sohbet grupları | Yapılmadı | kodda yok | |
| 1.2 | Topluluk tüketim ortalaması | Yapılmadı | kodda yok | |
| 1.3 | Araç yorumları | Yapılmadı | kodda yok | |
| 1.4 | Topluluk fiyat bildirimi | Yapılmadı | kodda yok | |
| 2.1 | Köprü/otoyol ücretleri | Yapılmadı | kodda yok | |
| 2.2 | Otoyollu/otoyolsuz karşılaştırma | Yapılmadı | kodda yok | Tek rota alınıyor |
| 2.4 | Ara duraklar | Yapılmadı | kodda yok | |
| 2.5 | Kişisel tüketim düzeltmesi | Yapılmadı | kodda yok | |
| 2.6 | Yük/yolcu/klima etkisi | Yapılmadı | kodda yok | |
| 2.7 | İl bazlı fiyat | Yapılmadı | kodda yok | Ülke geneli tek fiyat |
| 2.8 | Araç karşılaştırma | Yapılmadı | kodda yok | |
| 2.9 | EV şarj planlaması | Yapılmadı | kodda yok | |
| 2.10 | Diğer ulaşımla karşılaştırma | Yapılmadı | kodda yok | |
| 3.1 | Yolculuk geçmişi | Yapılmadı | kodda yok | Hesaplar saklanmıyor |
| 3.2 | Favori rotalar | Yapılmadı | kodda yok | |
| 3.3 | Yakıt defteri | Yapılmadı | kodda yok | |
| 3.4 | Masraf istatistikleri | Yapılmadı | kodda yok | |
| 3.5 | Bakım/evrak hatırlatıcı | Yapılmadı | kodda yok | |
| 4.1 | Zam/indirim bildirimi | Yapılmadı | kodda yok | |
| 4.2 | Fiyat geçmişi grafiği | Yapılmadı | kodda yok | Yalnızca son fiyat tutuluyor |
| 4.3 | Rota üstü istasyonlar | Yapılmadı | kodda yok | |
| 5.1 | Sonucu paylaş | Yapılmadı | kodda yok | |
| 5.2 | Başka uygulamadan konum paylaşımı | Kısmen | `APP/features/map/screens/map_screen.dart:41`, `BE/service/GeocodingService.java:140` | Kod iki tarafta da var; Android derlenmiyor, cihazda denenmedi |
| 5.3 | Navigasyona aktar | Yapılmadı | kodda yok | |
| 5.5 | Çoklu dil | Yapılmadı | kodda yok | |
| 5.6 | Çevrimdışı çalışma | Yapılmadı | kodda yok | |
| 6.1 | Web admin paneli | Kısmen | `BE/controller/AdminController.java` | 5 REST endpoint var; arayüz yok |
| 6.2 | Otomatik fiyat güncelleme | Kısmen | `BE/service/FuelPriceService.java:69` | Görev var; API anahtarı tanımsız, elektrik kapsam dışı |

Yalnızca dosyanın özet tablosunda kalan (ayrıntısı silinmiş) 4 madde de **Yapılmadı**: 1.5 Yolculuk ortağı, 2.3 Kişi başı maliyet, 2.11 CO₂ (yalnızca `trims.co2_g_km` kolonu var), 5.4 Ana ekran widget'ı.

### 7.2 `düzeltilmesiGerekenler.md` — 23 açık madde
Sonuç: **0 Yapıldı, 4 Kısmen, 19 Yapılmadı.**

| Madde | Konu | Durum | Not |
|---|---|---|---|
| 5 | `osrm.base-url` kullanılmıyor | Yapılmadı | `OsrmService.java:32` sabit adres |
| 6 | Yakıt doğrulaması iki yerde | Yapılmadı | `CalculationEngineService.java:121` |
| 8 | `.idea/` git'te | Yapılmadı | 6 dosya takipte |
| 9 | Varsayılan DB parolası kodda | Yapılmadı | `application.properties` |
| 10 | Backend IP'si sabit | Yapılmadı | `api_client.dart:7` |
| F1 | Tema kullanılmıyor, renkler gömülü | Yapılmadı | |
| F2 | Yüzey renkleri tutarsız | Yapılmadı | |
| F3 | Seçili araç haritada görünmüyor | Yapılmadı | Ana araç otomatik seçilmiyor |
| F4 | Koyu panel / açık harita | Yapılmadı | |
| F5 | Fiyat ekranı | Kısmen | Sistem fiyatı eklendi; ham koordinat ve aynı ikon duruyor |
| F6 | Renk anlamları değişken | Yapılmadı | |
| F7 | Yazı ölçeği/font | Yapılmadı | |
| F8 | Türkçe sayı biçimi | Kısmen | Tarih ve PHEV birimi düzeltildi; para biçimi duruyor |
| F9 | Rota önizlemesi/adres yok | Yapılmadı | |
| F10 | OSM atfı eksik | Yapılmadı | |
| F11 | Araç ekleme sihirbazı | Yapılmadı | |
| F12 | Ham hata mesajları | Kısmen | Fiyat yükleme hatası anlaşılır; diğerleri ham |
| F13 | Düşük kontrast | Yapılmadı | |
| F14 | Köşe/boşluk tutarsız | Yapılmadı | |
| F15 | Sabit yükseklik, süre yok | Yapılmadı | |
| F16 | Harita işaretçileri | Yapılmadı | |
| F17 | Küçük dokunma alanı | Yapılmadı | |
| F18 | `withOpacity` | Kısmen | 1 yerde `withValues`; 10 yer kaldı |

### 7.3 Listede olmayan, kodda yapılmış özellikler

| Özellik | Kanıt |
|---|---|
| Rota bazlı maliyet (şehir içi/otoyol ayrımıyla) | `CalculationEngineService`, `OsrmService` |
| Gidiş-dönüş hesabı | `CalculationEngineService.java:78` |
| PHEV elektrik + benzin hesabı | `CalculationEngineService.java:169` |
| LPG hesabı | `CalculationEngineService.java:149` |
| Garaj (5 araç, ana araç) | `UserVehicleService`, `my_vehicles_screen.dart` |
| Özel yakıt fiyatı girme | `fuel_price_screen.dart` |
| Fiyat güncelliği uyarısı | `FuelPriceService.isStale`, iki Flutter ekranı |
| Adres arama ve önbelleği | `GeocodingService`, `address_search_bar.dart` |
| Koordinat / Maps linki yapıştırma | `address_search_bar.dart:59` |
| Rota çizgili sonuç haritası | `route_result_screen.dart:398` |
| Araç önerisi (yalnızca backend) | `VehicleController`, `AdminController` |

## 8. Ders Gereksinimleri Uyum Kontrolü

| # | Ders gereksinimi | Hedef | Mevcut (gerçek sayı/durum) | Durum | Eksik/Fark |
|---|---|---|---|---|---|
| 1 | Veri modeli: tablo/koleksiyon sayısı | en az 15 | 6 | Kısmen | **9 tablo** |
| 2 | Tablolar arası ilişkiler ve veri bütünlüğü | tanımlı | 3 FK, 3 tane 1-N, 3 unique | Kısmen | Kullanıcı FK'si ve CHECK kısıtı yok |
| 3 | CRUD işlemleri | uygulama ihtiyacına uygun | Backend'de `user_vehicles` için tam CRUD | Kısmen | Mobilde araç düzenleme yok; katalog yönetimi yok |
| 4 | Mobil ekran sayısı | en az 15 | 5 | Kısmen | **10 ekran** |
| 5 | Loading / Error / Empty state | tüm ekranlarda | Veri çeken 4 ekranın 1'inde eksiksiz (FuelPriceScreen) | Kısmen | 3 ekran eksik |
| 6 | Responsive tasarım yaklaşımı | var | Ekran boyutuna göre düzen yok | Yapılmadı | Yaklaşımın tamamı |
| 7 | Online backend entegrasyonu (mock değil) | var | Gerçek REST, 11 endpoint; yalnızca yerel ağ | Kısmen | İnternet erişimi |
| 8 | Backend internetten erişilebilir (deploy) | var | Deploy dosyası ve canlı URL yok [D1] | Yapılmadı | Tamamı |
| 9 | Kayıt / giriş / çıkış / oturum | var | Yok | Yapılmadı | 4 kalemin tamamı |
| 10 | Yetkisiz kullanıcının korumalı alana erişiminin engellenmesi | var | Başlık filtreleri var, atlatılabiliyor | Kısmen | Gerçek kimlik, mobil koruma |
| 11 | Çoklu rol (en az 2-3 rol) | var | 0 | Yapılmadı | En az 2-3 rol |
| 12 | Role göre farklı ekran/menü | var | Yok | Yapılmadı | Tamamı |
| 13 | İşlem bazlı yetki (C/R/U/D) | var | Yok | Yapılmadı | Tamamı |
| 14 | Yetkilendirmenin backend'de de uygulanması | var | Filtre düzeyinde, rolsüz | Kısmen | Rol tabanlı yetki |
| 15 | Android veya iOS'ta çalışır durum | var | Son commit Android'de derlenmiyor; iOS denenmedi | Yapılmadı | Derleme hatası |
| 16 | PDD dokümantasyonu (docs/ yapısı) | kapsamlı | `docs/` yok; kökte 4 `.md` | Yapılmadı | Tamamı |
| 17 | Prompt dokümanlarının (docs/prompts) düzenli takibi | var | Yok | Yapılmadı | Tamamı |
| 18 | Doküman–kod tutarlılığı | tutarlı | 10 çelişki (Bölüm 9.4) | Kısmen | 10 düzeltme |

**Toplam: 0 Yapıldı, 9 Kısmen, 9 Yapılmadı.**

## 9. PDD Dokümantasyon Durumu

### 9.1 `docs/` klasörü
Yok.

### 9.2 Beklenen belgeler

| Belge | Var mı | Not |
|---|---|---|
| Proje genel bakış | Hayır | Kök README yok |
| Fonksiyonel gereksinimler | Kısmen | `yeni_gereksinimler.md` aday listesi; kabul kriteri yok |
| Teknik mimari | Hayır | |
| Veritabanı tasarımı | Hayır | Yalnızca SQL yorumları |
| UI/UX yönergeleri | Kısmen | `Öneriler.md`; palet kararı verilmemiş |
| Auth/yetkilendirme | Hayır | |
| Modül: kullanıcı yönetimi | Hayır | |
| Modül: rol yönetimi | Hayır | |
| Modül: dashboard | Hayır | |
| Modül: bildirim | Hayır | Yalnızca 0.2 aday maddesi |
| Modül: raporlama | Hayır | Yalnızca 3.4 aday maddesi |
| Prompt dokümanları | Hayır | Gereksinim → prompt → kod → test izi yok |

### 9.3 PDD'ye dönüştürülebilecek dosyalar

| Mevcut dosya | Önerilen yer |
|---|---|
| `yeni_gereksinimler.md` | `docs/01-fonksiyonel-gereksinimler.md` |
| `Öneriler.md` | `docs/04-ui-ux-yonergeleri.md` |
| `en_son_yapilanlar.md` | `docs/degisiklik-gunlugu.md` (prompt kayıtlarına kaynak) |
| `düzeltilmesiGerekenler.md` | `docs/bilinen-sorunlar.md` |
| `PROJE_DURUMU.md` Bölüm 1–4 | `docs/` altında genel bakış, mimari, veritabanı, auth belgelerine kaynak |

### 9.4 Doküman–kod çelişkileri (10)

| # | Dosya | Söylenen | Kodun gerçeği |
|---|---|---|---|
| 1 | `yeni_gereksinimler.md` 6.1 | Admin endpoint'leri korumasız | `AdminKeyFilter` eklendi |
| 2 | `yeni_gereksinimler.md` 5.2 | Eski ad "Yol Hesaplayıcı"; mobil tarafı yapılacak | Ad "Yakıt Pusulası"; share intent kodu yazılmış |
| 3 | `yeni_gereksinimler.md` 0.1 | `düzeltilmesiGerekenler.md` 3 ve 7'ye atıf | O maddeler listeden çıkarılmış |
| 4 | `yeni_gereksinimler.md` özet tablosu | 34 madde | Ayrıntılı bölümde 30 (1.5, 2.3, 2.11, 5.4 silinmiş) |
| 5 | `en_son_yapilanlar.md` 3 | Endpoint'ler artık korunuyor | Filtreler atlatılabiliyor (Bölüm 4) |
| 6 | `düzeltilmesiGerekenler.md` F5 | API fiyatı ekranda hiç gösterilmiyor | Artık gösteriliyor |
| 7 | `DB/V5__seed_vehicles.sql` başlığı | ~20 model, ~38 trim | 21 model, 44 trim |
| 8 | `APP/features/vehicle/screens/vehicle_selection_screen.dart:7` | "3 adımlı" akış | 4 adım |
| 9 | `APP/app.dart` yorumu | Araç yoksa araç seçimi açılır | Her zaman harita açılır |
| 10 | `mobile_app/README.md` | Flutter şablon metni | Projeyi anlatmıyor |

## 10. Bilinen Sorunlar, Riskler ve Teknik Borç

| # | Önem | Tür | Açıklama | Dosya | Önerilen düzeltme |
|---|---|---|---|---|---|
| 1 | Kritik | Derleme | Son commit Android'de derlenmiyor | `mobile_app/android/build.gradle.kts`, `mobile_app/pubspec.yaml` | Alt projelerin Java/Kotlin JVM hedefini eşitlemek veya paketi güncellemek |
| 2 | Kritik | Güvenlik | Filtreler ham URI'ye baktığı için atlatılabiliyor | `BE/filter/AdminKeyFilter.java`, `BE/filter/UserIdFilter.java` | Yetkiyi Spring Security'ye taşımak |
| 3 | Kritik | Güvenlik | Gerçek kimlik yok; `X-User-ID` doğrulanmıyor | `BE/filter/UserIdFilter.java` | JWT tabanlı hesap sistemi |
| 4 | Orta | Güvenlik | Varsayılan DB parolası kodda ve dokümanda; GitHub deposunun gizliliği DOĞRULANAMADI [D8] | `application.properties`, `düzeltilmesiGerekenler.md` | Varsayılanı kaldırıp parolayı değiştirmek |
| 5 | Orta | Güvenlik | Trafik şifrelenmemiş HTTP | `AndroidManifest.xml`, `api_client.dart` | HTTPS'e geçip cleartext'i kapatmak |
| 6 | Orta | Güvenlik | Açık endpoint'lerde rate limit yok; kötüye kullanım OSRM/Nominatim'in engellemesine yol açabilir | `GeocodingController`, `CalculateController`, `VehicleController` | İstek sınırı eklemek |
| 7 | Orta | Doğruluk | Fiyatlar güncellenmiyor (anahtar tanımsız, seed eski) | `FuelPriceService.java` | Anahtarı tanımlamak veya admin ekranı |
| 8 | Orta | Doğruluk | Yazılan özel fiyat sayıya çevrilemezse veya boşsa uyarısız sistem fiyatı kullanılıyor | `fuel_price_screen.dart` (`_calculate`) | Giriş doğrulaması |
| 9 | Orta | Doğruluk | Tüketim verisi boşsa 0 sayılıyor, maliyet 0 ₺ çıkabilir | `CalculationEngineService.java:199` | Veri yoksa hata dönmek |
| 10 | Orta | Doğruluk | Otoyol ayrımı ad/hız tahmini; 80 km/s altı otoyol "şehir içi" sayılıyor | `OsrmService.java:96` | OSRM yol sınıfı bilgisini kullanmak |
| 11 | Orta | Doğruluk | OSRM noktayı en yakın yola çekiyor; uzaklık kontrolü yok. Denemede Ankara–Hawaii için 4.575 km'lik "geçerli" rota döndü | `OsrmService.java` | Yola çekilme mesafesini kontrol etmek |
| 12 | Orta | Dayanıklılık | Ücretsiz OSRM ve Nominatim tek hata noktası; yedek yok | `OsrmService`, `GeocodingService` | Yedek servis veya kendi sunucusu |
| 13 | Orta | Dayanıklılık | Nominatim sınırı tüm aramaları sıraya sokuyor, istek thread'lerini bekletiyor | `GeocodingService.java:58` | Kuyruk ve zaman aşımı |
| 14 | Orta | Hata yönetimi | Garajda sil/ana yap hatası yakalanmıyor, silmede onay yok, silinen araç seçili kalabiliyor | `my_vehicles_screen.dart` | Hata mesajı, onay, seçimi sıfırlama |
| 15 | Orta | Hata yönetimi | Async işlem sonrası `mounted` kontrolü eksik; ekran kapanırsa hata | `map_screen.dart:94`, `:185`, `:193` | `mounted` kontrolü |
| 16 | Orta | Validasyon | Koordinat aralığı, öneri alanları ve admin fiyatı doğrulanmıyor (boş fiyat 500 verir) | `BE/dto/` | Bean Validation |
| 17 | Orta | İşlev | Öneri onaylanınca kataloğa araç eklenmiyor | `VehicleService.java` | Onayda trim kaydı oluşturmak |
| 18 | Orta | Dağıtım | Release sürümü debug anahtarıyla imzalı | `build.gradle.kts` | Release anahtarı |
| 19 | Düşük | Doğruluk | Zaten ana olan araç tekrar ana yapılırsa ana araçsız kalınabilir (kod okumasıyla; mobil menü bunu gizliyor) | `UserVehicleService.java` (`setPrimary`) | Toplu güncelleme sonrası entity'yi yenilemek |
| 20 | Düşük | Doğruluk | Araca kayıtlı `custom_fuel_price` hesapta kullanılmıyor | `CalculationEngineService.java:47` | Hesaba katmak veya kolonu kaldırmak |
| 21 | Düşük | Yasal | OSM atıf yazısı yok | `map_screen.dart`, `route_result_screen.dart` | Atıf widget'ı |
| 22 | Düşük | Ölü kod (backend) | webflux + `WebClientConfig`, `getAllowedFuels`, `findByUserIdAndIsPrimaryTrue`, okunmayan `osrm.base-url` | `pom.xml`, `BE/` | Temizlemek |
| 23 | Düşük | Ölü kod (mobil) | `getTrimDetail`, `reverseGeocode`, `updateBaseUrl`; 3 kullanılmayan paket | `APP/core/`, `pubspec.yaml` | Temizlemek |
| 24 | Düşük | Borç | `.idea/` takipte; yakıt kuralı backend'de 2, mobilde 1 yerde tekrar | `.idea/`, `models.dart` | Tek kaynağa indirmek |

## 11. Eksiklerin Özeti (Yol Haritası İçin Girdi)

**Önce**
- Android derleme hatası
- Filtre atlatma zafiyeti

**Tablolar:** en az **9** tablo daha (6 → 15)

**Ekranlar:** en az **10** ekran daha (5 → 15)
- Mevcut 3 ekranda eksik Loading/Error/Empty durumları
- Responsive yaklaşım

**Kimlik/rol altyapısı**
- Kullanıcı tablosu ve güvenli şifre saklama
- Kayıt, giriş, çıkış, oturum (token) — backend ve mobil
- En az 2-3 rol ve rol–yetki eşlemesi
- Backend'de işlem bazlı (C/R/U/D) yetki
- Mobilde korumalı rota ve role göre menü/ekran
- Anonim UUID'ye bağlı araçların hesaba taşınması
- Kimlik/yetki testleri

**Deploy**
- Backend ve PostgreSQL için barındırma
- Deploy yapılandırması (repoda yok)
- Ortam değişkenlerinin sunucuda tanımlanması
- HTTPS ve mobilde yapılandırılabilir backend adresi
- Güncel, imzalı APK

**PDD dokümanları**
- `docs/` yapısı ve kök README
- Genel bakış, fonksiyonel gereksinimler, mimari, veritabanı, UI/UX, auth
- Modül dokümanları: kullanıcı, rol, dashboard, bildirim, raporlama
- `docs/prompts` ve gereksinim → prompt → kod → test izlenebilirliği
- 10 doküman–kod çelişkisi

## 12. Doğrulanamayan Noktalar

Toplam **8** madde.

| Kod | DOĞRULANAMADI olan nokta | Doğrulamak için gereken |
|---|---|---|
| D1 | Repo dışında deploy edilmiş bir backend var mı | Varsa canlı URL |
| D2 | Canlı veritabanının sürümü ve içeriği (satır sayıları, güncel fiyatlar) | Veritabanında okuma izni veya sorgu çıktısı (dokunmama kuralı nedeniyle bağlanılmadı) |
| D3 | CollectAPI entegrasyonu çalışıyor mu | Geçerli `COLLECTAPI_KEY` ile bir senkron logu |
| D4 | Backend güncel şemayla sorunsuz açılıyor mu | Backend açılış logu |
| D5 | Seed tüketim değerleri gerçeğe uygun mu | Verilerin kaynağı |
| D6 | GPS, harita, paylaşım, güvenli depolama cihazda çalışıyor mu | Derleme düzeltildikten sonra telefonda deneme |
| D7 | iOS'ta çalışıyor mu | Mac + Xcode ile derleme |
| D8 | GitHub deposu herkese açık mı (kodda varsayılan parola var) | Deponun görünürlük ayarı |

---
**git status doğrulaması (06.12.2026):** `?? PROJE_DURUMU.md` — `PROJE_DURUMU.md` dışında hiçbir dosya değişmedi.
