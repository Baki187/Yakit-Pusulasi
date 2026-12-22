# 04 — Veritabanı Tasarımı

Taslak v1 — 19 Aralık 2026. Veritabanı: PostgreSQL (geliştirmede 14.x). Şema yönetimi:
Flyway migration'ları; Hibernate `ddl-auto=validate`. Adlandırma kuralları:
`07-coding-standards.md` Bölüm 4.

Gösterim: **[Mevcut]** kodda var, **[Değişecek]** var ama değişecek, **[Yeni]** yok.
Öncelik sütunu `02-functional-requirements.md` ile aynıdır (M / S / C).

## 1. Özet

| Grup | Tablolar | Adet |
|---|---|---|
| Araç kataloğu | `brands`, `models`, `trims` | 3 |
| Kullanıcı araçları ve öneriler | `user_vehicles`, `vehicle_suggestions` | 2 |
| Yakıt fiyatı | `fuel_prices` | 1 |
| Kimlik ve yetki | `users`, `roles`, `permissions`, `role_permissions`, `user_roles`, `refresh_tokens` | 6 |
| Kayıtlı rotalar ve defter | `saved_routes`, `saved_route_stops`, `fuel_logs`, `route_calculations` | 4 |
| Geçiş ücretleri | `toll_points`, `toll_roads` | 2 |
| Bildirim | `notifications`, `notification_preferences` | 2 |
| Yönetim | `audit_logs`, `app_settings` | 2 |
| **Çekirdek toplam** | | **22** |
| İl bazlı fiyat (C) | `provinces`, `province_fuel_prices` | 2 |
| Push bildirim (C) | `device_tokens` | 1 |
| Topluluk (C) | `communities`, `community_members`, `community_messages`, `message_reports`, `user_blocks` | 5 |
| **Genel toplam** | | **30** |

Çekirdek 22 tablo ilk sürümün kapsamıdır; C katmanı çekirdek tamamlandıktan sonra eklenir.

## 2. İlişki şeması

```mermaid
erDiagram
    brands ||--o{ models : has
    models ||--o{ trims : has
    users ||--o{ user_vehicles : owns
    trims ||--o{ user_vehicles : "is based on"
    users ||--o{ vehicle_suggestions : submits
    users ||--o{ user_roles : has
    roles ||--o{ user_roles : assigned
    roles ||--o{ role_permissions : grants
    permissions ||--o{ role_permissions : included
    users ||--o{ refresh_tokens : holds
    users ||--o{ saved_routes : saves
    saved_routes ||--o{ saved_route_stops : contains
    user_vehicles ||--o{ saved_routes : "used by"
    user_vehicles ||--o{ fuel_logs : records
    users ||--o{ fuel_logs : writes
    users ||--o{ route_calculations : performs
    trims ||--o{ route_calculations : "calculated for"
    users ||--o{ notifications : receives
    users ||--o{ device_tokens : registers
    users ||--|| notification_preferences : configures
    users ||--o{ audit_logs : "acts in"
```

`fuel_prices`, `toll_points`, `toll_roads` ve `app_settings` kullanıcıya bağlı değildir;
yalnızca son güncelleyen kullanıcıya (`updated_by`) referans verir.

## 3. Genel kurallar

1. Birincil anahtar `id BIGSERIAL`; ilişki tablolarında bileşik birincil anahtar.
2. Zaman alanları `TIMESTAMP`; `created_at DEFAULT NOW()`, gerektiğinde `updated_at`.
3. Para ve fiyat alanları `NUMERIC`, `double` yok.
4. Sabit değerli alanlar `VARCHAR` + **`CHECK`** kısıtı (yeni tablolarda zorunlu), değerler küçük harf.
5. Kullanıcıya ait tüm veri `users(id)`'ye yabancı anahtarla bağlıdır.
6. Konum geçmişi tutulmaz: `route_calculations` koordinat saklamaz; kayıtlı rotalar yalnızca kullanıcının bilerek kaydettiği noktaları içerir.
7. Şifre, token ve benzeri sırlar düz metin saklanmaz (parola: BCrypt özeti; yenileme token'ı: özeti).

## 4. Tablo tanımları

### 4.1 Araç kataloğu

**`brands` [Mevcut]** — FR-VEH-01, FR-VEH-06

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| name | VARCHAR(100) | NOT NULL, UNIQUE | Marka adı |
| country | VARCHAR(50) | | Menşe ülke |
| created_at | TIMESTAMP | DEFAULT NOW() | |

**`models` [Mevcut]** — FR-VEH-01, FR-VEH-06

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| brand_id | BIGINT | NOT NULL, FK → brands, ON DELETE CASCADE | |
| name | VARCHAR(150) | NOT NULL | Model adı |
| start_year | INTEGER | | |
| end_year | INTEGER | | NULL = hâlâ üretimde |
| | | UNIQUE (brand_id, name) | |

**`trims` [Mevcut]** — FR-VEH-01, FR-VEH-06. Donanım / motor seçeneği ve fabrika tüketimi.

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| model_id | BIGINT | NOT NULL, FK → models, ON DELETE CASCADE | |
| trim_name | VARCHAR(200) | | |
| year | INTEGER | | |
| engine_displacement_cc | INTEGER | | |
| engine_power_hp | INTEGER | | |
| engine_fuel_type | VARCHAR(20) | NOT NULL | `diesel`, `petrol`, `electric`, `phev`, `hev` (fabrika, değişmez) |
| consumption_city_l_100km | NUMERIC(5,2) | | Şehir içi (elektrikli araçta kWh/100 km) |
| consumption_highway_l_100km | NUMERIC(5,2) | | Otoyol |
| consumption_electric_kwh_100km | NUMERIC(5,2) | | PHEV elektrik modu tüketimi |
| electric_range_km | INTEGER | | BEV ve PHEV |
| co2_g_km | INTEGER | | FR-CALC-07 için |
| data_source | VARCHAR(20) | DEFAULT 'manual' | `eea`, `carquery`, `manual`, `user` |
| verified | BOOLEAN | DEFAULT FALSE | |
| created_at | TIMESTAMP | DEFAULT NOW() | |

İndeksler: `idx_trims_model_id`, `idx_models_brand_id`.

### 4.2 Kullanıcı araçları ve öneriler

**`user_vehicles` [Değişecek]** — FR-VEH-02, FR-VEH-03, FR-VEH-07

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| user_id | BIGINT | NOT NULL, FK → users, ON DELETE CASCADE | **Değişiklik:** eskiden anonim `VARCHAR(100)` UUID idi |
| trim_id | BIGINT | NOT NULL, FK → trims | |
| nickname | VARCHAR(100) | | |
| active_fuel_type | VARCHAR(20) | NOT NULL, CHECK IN (`diesel`,`petrol`,`lpg`,`electric`) | Kullanıcının o an kullandığı yakıt |
| custom_fuel_price | NUMERIC(8,2) | CHECK (> 0) | NULL ise güncel fiyat |
| consumption_adjustment_percent | NUMERIC(5,2) | CHECK BETWEEN -50 AND 100 | **Yeni.** Fabrika tüketimine yüzde fark |
| custom_consumption_city_l_100km | NUMERIC(5,2) | CHECK (> 0) | **Yeni.** Doğrudan değer (şehir içi) |
| custom_consumption_highway_l_100km | NUMERIC(5,2) | CHECK (> 0) | **Yeni.** Doğrudan değer (otoyol) |
| is_primary | BOOLEAN | NOT NULL DEFAULT FALSE | |
| created_at | TIMESTAMP | DEFAULT NOW() | |

Kısıtlar ve indeksler:
- `uq_user_vehicles_primary`: `UNIQUE (user_id) WHERE is_primary` — kullanıcı başına en fazla bir ana araç, veritabanı düzeyinde.
- `chk_user_vehicles_consumption_mode`: yüzde düzeltme ile doğrudan tüketim değeri aynı anda dolu olamaz.
- `idx_user_vehicles_user_id`.
- Araç sayısı sınırı (varsayılan 5) servis katmanında, `app_settings.max_vehicles_per_user` ile uygulanır.

Tüketim önceliği (iş kuralı): doğrudan değer doluysa o kullanılır; yoksa yüzde fark doluysa fabrika × (1 + yüzde/100); ikisi de boşsa fabrika değeri.

**`vehicle_suggestions` [Değişecek]** — FR-VEH-04, FR-VEH-05

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| user_id | BIGINT | FK → users, ON DELETE SET NULL | **Değişiklik:** eskiden anonim UUID |
| brand_name | VARCHAR(100) | NOT NULL | |
| model_name | VARCHAR(150) | NOT NULL | |
| year | INTEGER | | |
| engine_info | TEXT | | |
| fuel_type | VARCHAR(20) | | |
| consumption_data | JSONB | | |
| status | VARCHAR(20) | NOT NULL DEFAULT 'pending', CHECK IN (`pending`,`approved`,`rejected`) | |
| admin_note | TEXT | | |
| reviewed_by | BIGINT | FK → users, ON DELETE SET NULL | **Yeni** |
| approved_trim_id | BIGINT | FK → trims, ON DELETE SET NULL | **Yeni.** Onaylanınca oluşan donanım (FR-VEH-05) |
| submitted_at | TIMESTAMP | DEFAULT NOW() | |
| reviewed_at | TIMESTAMP | | |

İndeks: `idx_suggestions_status`.

### 4.3 Yakıt fiyatı

**`fuel_prices` [Değişecek]** — FR-FUEL-01, FR-FUEL-02, FR-FUEL-04, FR-NOTIF-04

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| fuel_type | VARCHAR(20) | NOT NULL, UNIQUE, CHECK IN (`petrol`,`diesel`,`lpg`,`electric`) | |
| price_tl | NUMERIC(8,3) | NOT NULL, CHECK (> 0) | Elektrik: kWh başına ₺ |
| updated_at | TIMESTAMP | DEFAULT NOW() | |
| updated_by | BIGINT | FK → users, ON DELETE SET NULL | **Yeni** |

Fiyat geçmişi tutulmaz. Zam bildirimi, güncelleme anında eski değer ile yeni değerin karşılaştırılmasıyla üretilir.

### 4.4 Kimlik ve yetki

**`users` [Yeni]** — FR-AUTH-01..08, FR-ROLE-07

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| email | VARCHAR(254) | NOT NULL | Küçük harfe çevrilerek saklanır |
| password_hash | VARCHAR(100) | NOT NULL | BCrypt özeti |
| display_name | VARCHAR(80) | NOT NULL | |
| status | VARCHAR(20) | NOT NULL DEFAULT 'active', CHECK IN (`active`,`blocked`) | |
| preferred_language | VARCHAR(5) | NOT NULL DEFAULT 'tr', CHECK IN (`tr`,`en`) | FR-I18N-01 |
| route_retention | VARCHAR(10) | NOT NULL DEFAULT 'unlimited', CHECK IN (`1m`,`3m`,`12m`,`unlimited`) | FR-ROUTE-05. Kayıtlı rotaların saklama süresi |
| created_at | TIMESTAMP | DEFAULT NOW() | |
| updated_at | TIMESTAMP | DEFAULT NOW() | |
| last_login_at | TIMESTAMP | | |

Kısıt: `uq_users_email_lower` — `UNIQUE (LOWER(email))`.

**`roles` [Yeni]** — FR-ROLE-01, FR-ROLE-02

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| code | VARCHAR(30) | NOT NULL, UNIQUE | `SUPER_ADMIN`, `ADMIN`, `USER`, `GUEST` |
| name | VARCHAR(60) | NOT NULL | Görünen ad |
| description | VARCHAR(200) | | |

`GUEST` rolü, hesapsız isteklere uygulanan yetkileri tanımlamak için vardır; hiçbir `users` kaydına atanmaz.

**`permissions` [Yeni]** — FR-ROLE-02

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| code | VARCHAR(50) | NOT NULL, UNIQUE | Örn. `FUEL_PRICE_UPDATE` |
| description | VARCHAR(200) | | |

Başlangıç yetki kodları: `CATALOG_READ`, `CALC_RUN`, `VEHICLE_OWN_MANAGE`, `ROUTE_OWN_MANAGE`, `FUEL_LOG_OWN_MANAGE`, `NOTIFICATION_OWN_READ`, `SUGGESTION_CREATE`, `PROFILE_OWN_MANAGE`, `FUEL_PRICE_UPDATE`, `CATALOG_MANAGE`, `SUGGESTION_REVIEW`, `TOLL_EDIT`, `USER_VIEW`, `USER_BLOCK`, `STATS_VIEW`, `ROLE_ASSIGN`, `AUDIT_VIEW`, `SETTINGS_EDIT`. Hangi rolün hangi yetkiye sahip olduğu matrisi `06-authentication-authorization.md` içinde.

**`role_permissions` [Yeni]**

| Sütun | Tip | Kısıt |
|---|---|---|
| role_id | BIGINT | FK → roles, ON DELETE CASCADE |
| permission_id | BIGINT | FK → permissions, ON DELETE CASCADE |
| | | PK (role_id, permission_id) |

**`user_roles` [Yeni]** — FR-ROLE-05

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| user_id | BIGINT | FK → users, ON DELETE CASCADE | |
| role_id | BIGINT | FK → roles, ON DELETE RESTRICT | |
| assigned_by | BIGINT | FK → users, ON DELETE SET NULL | |
| assigned_at | TIMESTAMP | DEFAULT NOW() | |
| | | PK (user_id, role_id) | |

**`refresh_tokens` [Yeni]** — FR-AUTH-03, FR-AUTH-04

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| user_id | BIGINT | NOT NULL, FK → users, ON DELETE CASCADE | |
| token_hash | VARCHAR(100) | NOT NULL, UNIQUE | Token'ın özeti; düz değer saklanmaz |
| expires_at | TIMESTAMP | NOT NULL | |
| revoked_at | TIMESTAMP | | Doluysa geçersiz |
| created_at | TIMESTAMP | DEFAULT NOW() | |

İndeks: `idx_refresh_tokens_user_id`.

### 4.5 Kayıtlı rotalar ve yakıt defteri

**`saved_routes` [Yeni]** — FR-ROUTE-01..05

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| user_id | BIGINT | NOT NULL, FK → users, ON DELETE CASCADE | |
| user_vehicle_id | BIGINT | FK → user_vehicles, ON DELETE SET NULL | Araç silinirse rota kalır |
| name | VARCHAR(100) | NOT NULL | |
| origin_label | VARCHAR(200) | NOT NULL | |
| origin_lat | NUMERIC(9,6) | NOT NULL, CHECK BETWEEN -90 AND 90 | |
| origin_lng | NUMERIC(9,6) | NOT NULL, CHECK BETWEEN -180 AND 180 | |
| destination_label | VARCHAR(200) | NOT NULL | |
| destination_lat | NUMERIC(9,6) | NOT NULL, aynı CHECK | |
| destination_lng | NUMERIC(9,6) | NOT NULL, aynı CHECK | |
| round_trip | BOOLEAN | NOT NULL DEFAULT FALSE | |
| days_per_week | SMALLINT | CHECK BETWEEN 1 AND 7 | FR-ROUTE-04 |
| passenger_count | SMALLINT | NOT NULL DEFAULT 1, CHECK BETWEEN 1 AND 9 | FR-CALC-06 |
| created_at | TIMESTAMP | DEFAULT NOW() | |
| updated_at | TIMESTAMP | DEFAULT NOW() | |
| last_used_at | TIMESTAMP | NOT NULL DEFAULT NOW() | Kayıt, düzenleme veya yeniden hesaplamada güncellenir; saklama süresi buna göre işler |
| | | UNIQUE (user_id, name) | |

İndeks: `idx_saved_routes_user_id`.

Süre dolumu: günlük temizlik görevi, sahibinin `users.route_retention` değerine göre `last_used_at` tarihi süreyi aşan rotaları siler (`unlimited` olanlara dokunmaz). Görev, zamanlanmış dış çağrıyla tetiklenir (Render uyku modu nedeniyle).

**`saved_route_stops` [Yeni]** — FR-CALC-02, FR-ROUTE-01

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| saved_route_id | BIGINT | NOT NULL, FK → saved_routes, ON DELETE CASCADE | |
| position | SMALLINT | NOT NULL, CHECK (>= 1) | Duraklar arası sıra |
| label | VARCHAR(200) | NOT NULL | |
| lat | NUMERIC(9,6) | NOT NULL | |
| lng | NUMERIC(9,6) | NOT NULL | |
| | | UNIQUE (saved_route_id, position) | |

Durak sayısı üst sınırı servis katmanında `app_settings.max_route_stops` (varsayılan 8) ile uygulanır.

**`fuel_logs` [Yeni]** — FR-LOG-01..05

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| user_id | BIGINT | NOT NULL, FK → users, ON DELETE CASCADE | |
| user_vehicle_id | BIGINT | NOT NULL, FK → user_vehicles, ON DELETE CASCADE | |
| fueled_at | DATE | NOT NULL | |
| fuel_type | VARCHAR(20) | NOT NULL, CHECK IN (`diesel`,`petrol`,`lpg`,`electric`) | |
| liters | NUMERIC(7,2) | NOT NULL, CHECK (> 0) | Elektrik için kWh |
| total_cost_tl | NUMERIC(9,2) | NOT NULL, CHECK (>= 0) | |
| odometer_km | INTEGER | NOT NULL, CHECK (>= 0) | |
| is_full_tank | BOOLEAN | NOT NULL DEFAULT FALSE | Gerçek tüketim hesabı için |
| created_at | TIMESTAMP | DEFAULT NOW() | |

İndeks: `idx_fuel_logs_vehicle_date` (`user_vehicle_id`, `fueled_at`).

**`route_calculations` [Yeni]** — FR-CALC-10, FR-ADMIN-03

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| user_id | BIGINT | FK → users, ON DELETE SET NULL | Misafir hesaplamalarında NULL |
| trim_id | BIGINT | FK → trims, ON DELETE SET NULL | Popüler araç istatistiği için |
| distance_km | NUMERIC(8,2) | NOT NULL | |
| fuel_cost_tl | NUMERIC(9,2) | NOT NULL | |
| toll_cost_tl | NUMERIC(9,2) | NOT NULL DEFAULT 0 | |
| total_cost_tl | NUMERIC(9,2) | NOT NULL | |
| round_trip | BOOLEAN | NOT NULL DEFAULT FALSE | |
| stop_count | SMALLINT | NOT NULL DEFAULT 0 | |
| created_at | TIMESTAMP | DEFAULT NOW() | |

Koordinat veya adres saklanmaz. İndeksler: `idx_route_calculations_created_at`, `idx_route_calculations_trim_id`.

### 4.6 Geçiş ücretleri

**`toll_points` [Yeni]** — FR-TOLL-01, FR-TOLL-03, FR-TOLL-04. Köprü ve tüneller.

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| name | VARCHAR(100) | NOT NULL, UNIQUE | Örn. Osmangazi Köprüsü |
| type | VARCHAR(20) | NOT NULL, CHECK IN (`bridge`,`tunnel`) | |
| latitude | NUMERIC(9,6) | NOT NULL | Geçiş noktası |
| longitude | NUMERIC(9,6) | NOT NULL | |
| detection_radius_m | INTEGER | NOT NULL DEFAULT 300, CHECK (> 0) | Rota bu yarıçap içinden geçerse ücret eklenir |
| price_tl | NUMERIC(8,2) | NOT NULL, CHECK (>= 0) | Otomobil sınıfı |
| tariff_date | DATE | NOT NULL | Tarifenin geçerlilik tarihi |
| active | BOOLEAN | NOT NULL DEFAULT TRUE | |
| updated_at | TIMESTAMP | DEFAULT NOW() | |
| updated_by | BIGINT | FK → users, ON DELETE SET NULL | |

**`toll_roads` [Yeni]** — FR-TOLL-02, FR-TOLL-03, FR-TOLL-04. Ücretli otoyol hatları.

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| name | VARCHAR(100) | NOT NULL, UNIQUE | Örn. Kuzey Marmara Otoyolu |
| road_ref | VARCHAR(30) | | Yol kodu (ör. `O-4`; birden fazlaysa virgülle `O-21,O-51`); rota adımlarıyla eşleme |
| name_pattern | VARCHAR(100) | | Yol kodu yoksa adım adıyla eşleme |
| full_price_tl | NUMERIC(8,2) | NOT NULL, CHECK (>= 0) | Köprü hariç tam parkur ücreti, otomobil |
| length_km | NUMERIC(6,1) | NOT NULL, CHECK (>= 2) | Tam parkur uzunluğu; ücret kullanılan mesafeyle orantılanır |
| min_lat, max_lat | NUMERIC(9,6) | alt < üst | Aynı yol kodunu paylaşan hatları ayıran sınır; boş = sınırsız |
| min_lng, max_lng | NUMERIC(9,6) | alt < üst | Aynı |
| tariff_date | DATE | NOT NULL | |
| active | BOOLEAN | NOT NULL DEFAULT TRUE | |
| updated_at | TIMESTAMP | DEFAULT NOW() | |
| updated_by | BIGINT | FK → users, ON DELETE SET NULL | |

Kısıt: `road_ref` ve `name_pattern`'den en az biri dolu olmalı (`CHECK`).

### 4.7 Bildirim

**`notifications` [Yeni]** — FR-NOTIF-01, FR-NOTIF-04

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| user_id | BIGINT | NOT NULL, FK → users, ON DELETE CASCADE | |
| type | VARCHAR(30) | NOT NULL, CHECK IN (`fuel_price_change`,`suggestion_approved`,`suggestion_rejected`) | |
| payload | JSONB | NOT NULL DEFAULT '{}' | Metin değil veri tutulur; mobil seçili dilde metne çevirir (FR-I18N-02) |
| is_read | BOOLEAN | NOT NULL DEFAULT FALSE | |
| created_at | TIMESTAMP | DEFAULT NOW() | |
| read_at | TIMESTAMP | | |

İndeksler: `idx_notifications_user_read` (`user_id`, `is_read`), `idx_notifications_user_created` (`user_id`, `created_at DESC`).

**`device_tokens` (C katmanı, push bildirimle birlikte)** — FR-NOTIF-02

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| user_id | BIGINT | NOT NULL, FK → users, ON DELETE CASCADE | |
| token | VARCHAR(255) | NOT NULL, UNIQUE | FCM token |
| platform | VARCHAR(10) | NOT NULL DEFAULT 'android', CHECK IN (`android`,`ios`) | |
| created_at | TIMESTAMP | DEFAULT NOW() | |
| last_seen_at | TIMESTAMP | DEFAULT NOW() | |

**`notification_preferences` [Yeni]** — FR-NOTIF-05

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| user_id | BIGINT | PK, FK → users, ON DELETE CASCADE | Kullanıcı başına en çok bir satır; satır yoksa varsayılanlar geçerlidir |
| fuel_price_alerts | BOOLEAN | NOT NULL DEFAULT TRUE | |
| updated_at | TIMESTAMP | DEFAULT NOW() | |

### 4.8 Yönetim

**`audit_logs` [Yeni]** — FR-ADMIN-04

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| id | BIGSERIAL | PK | |
| actor_user_id | BIGINT | FK → users, ON DELETE SET NULL | |
| action | VARCHAR(50) | NOT NULL | Örn. `LOGIN`, `ROLE_ASSIGNED`, `USER_BLOCKED`, `FUEL_PRICE_UPDATED` |
| target_type | VARCHAR(30) | CHECK (`modules/admin.md` Bölüm 3 listesi) | |
| target_id | VARCHAR(50) | | |
| details | JSONB | | Parola, token, konum, mesaj içeriği **yazılmaz** |
| created_at | TIMESTAMP | DEFAULT NOW() | |

İndeksler: `idx_audit_logs_created_at`, `idx_audit_logs_actor`. Salt okunur; güncelleme/silme uç noktası yoktur. 12 aydan eski kayıtları günlük bakım görevi siler.

**`app_settings` [Yeni]** — FR-ADMIN-05

| Sütun | Tip | Kısıt | Açıklama |
|---|---|---|---|
| setting_key | VARCHAR(60) | PK | |
| setting_value | VARCHAR(200) | NOT NULL | |
| description | VARCHAR(200) | | |
| updated_at | TIMESTAMP | DEFAULT NOW() | |
| updated_by | BIGINT | FK → users, ON DELETE SET NULL | |

Değerler tam sayıdır; aralıklar `modules/admin.md` Bölüm 3'tedir. Başlangıç anahtarları: `max_vehicles_per_user` = 5, `max_route_stops` = 8, `fuel_price_max_age_days` = 7, `calculation_stats_retention_months` = 12 (anonim `route_calculations` kayıtları bu süreden sonra silinir).

### 4.9 İl bazlı fiyat (C katmanı)

**`provinces`** — FR-FUEL-05

| Sütun | Tip | Kısıt |
|---|---|---|
| id | SMALLINT | PK (plaka kodu, 1–81) |
| name | VARCHAR(50) | NOT NULL, UNIQUE |

**`province_fuel_prices`** — FR-FUEL-05

| Sütun | Tip | Kısıt |
|---|---|---|
| province_id | SMALLINT | FK → provinces, ON DELETE CASCADE |
| fuel_type | VARCHAR(20) | CHECK IN (`petrol`,`diesel`,`lpg`) |
| price_tl | NUMERIC(8,3) | NOT NULL, CHECK (> 0) |
| updated_at | TIMESTAMP | DEFAULT NOW() |
| updated_by | BIGINT | FK → users, ON DELETE SET NULL |
| | | PK (province_id, fuel_type) |

Kaydı olmayan il için `fuel_prices` (ulusal) kullanılır.

### 4.10 Topluluk (C katmanı)

| Tablo | Sütunlar | Kısıtlar |
|---|---|---|
| `communities` | id, name, description, created_by, created_at | `name` UNIQUE; `created_by` FK → users, SET NULL |
| `community_members` | community_id, user_id, role (`manager`/`member`), joined_at | PK (community_id, user_id); iki FK CASCADE; her toplulukta en az bir `manager` (servis kuralı) |
| `community_messages` | id, community_id, user_id, body, created_at, deleted_at | `community_id` FK CASCADE; `user_id` FK SET NULL; `body` 1–1000 karakter CHECK |
| `message_reports` | id, message_id, reporter_id, reason, status (`open`/`resolved`), created_at | `message_id` FK CASCADE; `reporter_id` FK SET NULL |
| `user_blocks` | blocker_id, blocked_id, created_at | PK (blocker_id, blocked_id); `CHECK (blocker_id <> blocked_id)`; FK CASCADE |

## 5. CRUD matrisi

C: oluştur, R: oku, U: güncelle, D: sil. "—": bu işlem yok (bilerek).

| Tablo | C | R | U | D | Gereksinim |
|---|---|---|---|---|---|
| brands, models, trims | ADMIN | herkes | ADMIN | ADMIN | FR-VEH-01, 06 |
| user_vehicles | USER | sahibi | sahibi | sahibi | FR-VEH-02, 07 |
| vehicle_suggestions | USER | ADMIN (kendi önerisini USER) | ADMIN (onay/ret) | — | FR-VEH-04, 05 |
| fuel_prices | — (sabit 4 satır) | herkes | ADMIN | — | FR-FUEL-01, 02 |
| users | herkes (kayıt) | sahibi, ADMIN (liste) | sahibi, ADMIN (engelleme) | sahibi (hesap silme) | FR-AUTH, FR-ROLE-07 |
| roles, permissions, role_permissions | seed | SUPER_ADMIN | — | — | FR-ROLE-01, 02 |
| user_roles | SUPER_ADMIN | SUPER_ADMIN | — | SUPER_ADMIN | FR-ROLE-05 |
| refresh_tokens | giriş | sistem | iptal (revoke) | süre dolunca | FR-AUTH-03, 04 |
| saved_routes, saved_route_stops | USER | sahibi | sahibi | sahibi | FR-ROUTE |
| fuel_logs | USER | sahibi | sahibi | sahibi | FR-LOG |
| route_calculations | sistem | ADMIN (özet) | — | — | FR-CALC-10, FR-ADMIN-03 |
| toll_points, toll_roads | ADMIN | herkes | ADMIN | ADMIN (pasif yapma) | FR-TOLL |
| notifications | sistem | sahibi | sahibi (okundu) | sahibi | FR-NOTIF-01 |
| device_tokens | USER | sistem | sistem | sistem / sahibi | FR-NOTIF-02 |
| notification_preferences | sahibi (ilk değişiklikte) | sahibi | sahibi | sahibi (hesapla birlikte) | FR-NOTIF-05 |
| audit_logs | sistem | SUPER_ADMIN | — | — | FR-ADMIN-04 |
| app_settings | seed | SUPER_ADMIN | SUPER_ADMIN | — | FR-ADMIN-05 |

## 6. Veri bütünlüğü ve silme davranışı

1. **Hesap silme (FR-AUTH-07):** `users` satırı silinince `ON DELETE CASCADE` ile `user_vehicles`, `saved_routes` (ve durakları), `fuel_logs`, `notifications`, `device_tokens`, `notification_preferences`, `refresh_tokens`, `user_roles` silinir.
2. **Anonimleşenler:** `route_calculations.user_id`, `vehicle_suggestions.user_id`, `audit_logs.actor_user_id`, güncelleyen alanları `SET NULL` olur; istatistik ve denetim bütünlüğü korunur, kişi bağı kopar.
3. Bir araç silinince `fuel_logs` kayıtları da silinir; `saved_routes` kalır, `user_vehicle_id` boşalır.
4. `trims` silinmeye çalışılırsa kullanıcı aracı varsa engellenir (`user_vehicles.trim_id` FK, ON DELETE kuralı yok).
5. Rol silme engellenir (`user_roles.role_id` ON DELETE RESTRICT).
6. Birden fazla tabloya dokunan işlemler (ör. ana araç değiştirme, fiyat güncelleme + bildirim üretme, hesap silme) tek veritabanı işleminde (transaction) yapılır.

## 7. Migration planı

Mevcut: V1–V6 (değiştirilmez). Yeni sürümler bağımlılık sırasına göre eklenir; kesin
numaralar prompt'larda sabitlenir.

| Sürüm (plan) | İçerik |
|---|---|
| V7 | `users`, `roles`, `permissions`, `role_permissions`, `user_roles`, `refresh_tokens`; roller ve yetkiler seed |
| V8 | `user_vehicles` ve `vehicle_suggestions` kimlik dönüşümü; ana araç için kullanıcı başına tekil indeks |
| V9 | Araç modülü: `user_vehicles` kişisel tüketim sütunları ve kısıtları, `vehicle_suggestions` inceleme sütunları ve kısıtları, `trims` yakıt türü ve veri kaynağı kısıtları |
| V10 | Hesaplama modülü: `route_calculations` |
| V11 | Yakıt fiyatı modülü: `fuel_prices.updated_by` ve kısıtlar |
| V12 | Kayıtlı rotalar ve yakıt defteri: `saved_routes`, `saved_route_stops`, `fuel_logs` |
| V13 | `toll_points`, `toll_roads` |
| V14 | `notifications`, `notification_preferences` |
| V15 | `audit_logs`, `app_settings` (+ varsayılan ayarlar) |
| V16 (C) | `provinces`, `province_fuel_prices` |
| V17 (C) | topluluk tabloları |
| V18 (C) | `device_tokens` (push bildirim) |

V8 notu: mevcut `user_vehicles` ve `vehicle_suggestions` satırları anonim kimliğe aittir ve
hesaba taşınmaz (karar: FR-AUTH-06 ile anonim UUID kalkıyor). Migration bu satırları siler,
eski `user_id` sütununu kaldırır ve `BIGINT` yabancı anahtar sütununu ekler. Backend henüz
yayında olmadığı için canlı veri kaybı yoktur.

İlk `SUPER_ADMIN` migration ile değil, uygulama ilk açılışında ortam değişkenlerinden
(e-posta ve parola) oluşturulur; `SUPER_ADMIN` yoksa bir kez çalışır (FR-ROLE-06).
